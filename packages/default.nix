{
  self,
  nixpkgs,
  llm-agents,
  microsandbox-flake,
  sandboxSystems,
}:
let
  # The Linux architecture microsandbox VMs run on each host
  linuxSystem = system: if system == "aarch64-darwin" then "aarch64-linux" else system;

  # ── Profile definitions ───────────────────────────────────────────
  profiles = {
    personal = ../secrets/personal.enc.json;
    work = ../secrets/work.enc.json;
  };

  defaultProfile = "personal";

  # ── Package builders ──────────────────────────────────────────────
  mkPi = import ./mk-pi.nix;
  mkT3code = import ./mk-t3code.nix;
  mkPiBoxed = import ./mk-pi-boxed.nix;
  mkPiSession = import ./mk-pi-session.nix;
  mkPiClosure = import ./mk-pi-rootfs.nix;
  buildPiExtensions = import ./build-pi-extensions.nix;
  buildSkills = import ./build-skills.nix;

  # Build extensions for a given system
  mkExtensions =
    system:
    let
      pkgs = nixpkgs.legacyPackages.${system};
    in
    buildPiExtensions {
      inherit pkgs;
      src = "${self}/pi-extensions";
    };

  buildPackages =
    system:
    let
      pkgs = nixpkgs.legacyPackages.${system};
      jev = import ./jev.nix { inherit pkgs system; };
      # Use Pi's Node runtime. The standalone Bun binary forces Jiti to
      # resolve all extension imports itself and currently fails on some
      # transitive packages (for example @vscode/ripgrep in MorphSDK).
      upstream-pi = llm-agents.packages.${system}.pi.override { useBun = false; };

      # Build extensions for this platform
      ext = mkExtensions system;
      skills = buildSkills pkgs;

      # Extra tooling packages from llm-agents (available in all pi variants)
      llm-extra-pkgs =
        with llm-agents.packages.${system};
        [
          agent-browser
          zat
          semble
        ]
        ++ [ jev ];

      # Generate packages for each profile
      #   pi / pi-<profile>     — secrets only, no extensions
      #   pi-ext / pi-<profile>-ext — secrets + extensions + skills
      profilePackages = nixpkgs.lib.foldl' (acc: item: acc // item) { } (
        nixpkgs.lib.mapAttrsToList (
          profileName: secretsFile:
          let
            isDefault = profileName == defaultProfile;
            profileArg = if isDefault then null else profileName;
            baseName = if isDefault then "pi" else "pi-${profileName}";
          in
          {
            ${baseName} = mkPi {
              inherit pkgs;
              llm-agents-pi = upstream-pi;
              sops-file = secretsFile;
              profile = profileArg;
              extraPackages = llm-extra-pkgs;
            };
            ${baseName + "-ext"} = mkPi {
              inherit pkgs;
              llm-agents-pi = upstream-pi;
              sops-file = secretsFile;
              profile = if isDefault then "ext" else "${profileName}-ext";
              extensions = ext.extensions;
              inherit skills;
              themes = ext.themes;
              extraPackages = llm-extra-pkgs;
            };
          }
        ) profiles
      );

      # T3's Pi subprocesses inherit credentials decrypted by the parent.
      # Keep the executable named pi for T3's default binary discovery.
      t3Pi = mkPi {
        inherit pkgs;
        restoreGithubToken = true;
        llm-agents-pi = upstream-pi;
        extensions = ext.extensions;
        inherit skills;
        themes = ext.themes;
        extraPackages = llm-extra-pkgs;
      };
      upstreamClaude = llm-agents.packages.${system}.claude-code;
      bundledSkills = pkgs.linkFarm "agents-nix-skills" (
        map
          (name: {
            name = ".claude/skills/${name}";
            path = skills.${name};
          })
          [
            "agent-browser"
            "babysit-pr"
            "classify"
            "deepwiki"
            "develop-testing-strategy"
            "diagram-design"
            "github-actions"
            "gleam"
            "grugbrain"
            "herdr"
            "leaving-pr-comments"
            "share-output"
            "statechart"
            "technical-writing"
            "unslop"
          ]
      );
      claude = pkgs.writeShellApplication {
        name = "claude";
        runtimeInputs = llm-extra-pkgs ++ [ pkgs.python3 ];
        text = ''
          exec ${upstreamClaude}/bin/claude --add-dir=${bundledSkills} "$@"
        '';
        meta = {
          description = "Claude Code with bundled skills";
          mainProgram = "claude";
          inherit (upstreamClaude.meta) platforms;
        };
      };
      upstreamCodex = llm-agents.packages.${system}.codex;
      codex = pkgs.writeShellApplication {
        name = "codex";
        runtimeInputs = llm-extra-pkgs ++ [
          pkgs.coreutils
          pkgs.python3
        ];
        text = ''
          skills="${bundledSkills}/.claude/skills"
          codex_home="''${CODEX_HOME:-$HOME/.codex}"
          bundled_link="$codex_home/skills/agents-nix-bundled"

          # Update our bundle link on upgrades and preserve user-owned entries.
          mkdir -p -- "$codex_home/skills"
          if [[ -L "$bundled_link" ]]; then
            target=$(readlink -- "$bundled_link")
            if [[ "$target" != "$skills" && "$target" == /nix/store/*-agents-nix-skills/.claude/skills ]]; then
              ln -sfnT -- "$skills" "$bundled_link"
            fi
          elif [[ ! -e "$bundled_link" ]]; then
            ln -sT -- "$skills" "$bundled_link" || [[ -e "$bundled_link" || -L "$bundled_link" ]]
          fi

          exec ${upstreamCodex}/bin/codex "$@"
        '';
        meta = {
          description = "Codex with bundled skills";
          mainProgram = "codex";
          inherit (upstreamCodex.meta) platforms;
        };
      };
      upstream-t3 = llm-agents.packages.${system}.t3code.override {
        providerPackages =
          map (
            provider:
            if provider.pname == upstreamClaude.pname then
              claude
            else if provider.pname == upstreamCodex.pname then
              codex
            else
              provider
          ) llm-agents.packages.${system}.t3code.providerPackages
          ++ [ t3Pi ];
      };
      t3Packages = nixpkgs.lib.mapAttrs' (
        profileName: secretsFile:
        let
          profile = if profileName == defaultProfile then null else profileName;
          name = if profile == null then "t3code" else "t3code-${profile}";
        in
        {
          inherit name;
          value = mkT3code {
            inherit pkgs profile;
            t3code = upstream-t3;
            sops-file = secretsFile;
            extraPackages = [ jev ];
          };
        }
      ) profiles;

      # Shared sandbox setup (used by both boxed and session packages)
      # Only built where microsandbox is supported
      sandboxPackages =
        if builtins.elem system sandboxSystems then
          let
            linuxSys = linuxSystem system;
            pkgs-linux = nixpkgs.legacyPackages.${linuxSys};
            upstream-pi-linux = llm-agents.packages.${linuxSys}.pi.override { useBun = false; };
            # The pinned microsandbox builds against system zstd and SQLite.
            msb = microsandbox-flake.packages.${system}.msb.overrideAttrs (old: {
              nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [ pkgs.pkg-config ];
              buildInputs = (old.buildInputs or [ ]) ++ [
                pkgs.sqlite
                pkgs.zstd
              ];
            });

            # Build extensions for the target Linux arch
            ext-linux = mkExtensions linuxSys;
            linuxSkills = buildSkills pkgs-linux;

            # Extra tooling packages available inside the VM
            extraPackages =
              (with pkgs-linux; [
                mise
                gh
                fd
                ripgrep
              ])
              ++ [
                (import ./jev.nix {
                  pkgs = pkgs-linux;
                  system = linuxSys;
                })
              ]
              ++ (with llm-agents.packages.${linuxSys}; [
                agent-browser
                zat
                semble
              ]);

            # Entrypoint script that sets PATH inside the VM so all tools are discoverable.
            # Using an entrypoint script instead of msb --env because --env interferes
            # with the --secret mechanism for unexploitable secrets.
            entrypoint = pkgs-linux.writeShellScript "entrypoint" ''
              export PATH="${
                pkgs-linux.lib.makeBinPath ([ upstream-pi-linux ] ++ extraPackages)
              }:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"
              exec "$@"
            '';

            closure = mkPiClosure {
              pkgs = pkgs-linux;
              llm-agents-pi = upstream-pi-linux;
              extensions = ext-linux.extensions;
              skills = linuxSkills;
              themes = ext-linux.themes;
              inherit extraPackages entrypoint;
            };

            # Boxed packages: one-shot msb run with pi
            boxed = nixpkgs.lib.mapAttrs' (
              profileName: secretsFile:
              let
                isDefault = profileName == defaultProfile;
                profileArg = if isDefault then null else profileName;
              in
              {
                name = if isDefault then "pi-boxed" else "pi-${profileName}-boxed";
                value = mkPiBoxed {
                  inherit
                    pkgs
                    closure
                    entrypoint
                    msb
                    ;
                  sops-file = secretsFile;
                  llm-agents-pi = upstream-pi;
                  llm-agents-pi-linux = upstream-pi-linux;
                  profile = profileArg;
                  extensions = ext-linux.extensions;
                  skills = linuxSkills;
                  themes = ext-linux.themes;
                };
              }
            ) profiles;

            # Session packages: stateful VMs with docker-style lifecycle
            session = nixpkgs.lib.mapAttrs' (
              profileName: secretsFile:
              let
                isDefault = profileName == defaultProfile;
                profileArg = if isDefault then null else profileName;
              in
              {
                name = if isDefault then "pi-session" else "pi-${profileName}-session";
                value = mkPiSession {
                  inherit
                    pkgs
                    closure
                    entrypoint
                    msb
                    ;
                  sops-file = secretsFile;
                  profile = profileArg;
                };
              }
            ) profiles;

          in
          boxed // session
        else
          { };

    in
    profilePackages
    // t3Packages
    // sandboxPackages
    // {
      claude-code = claude;
      inherit codex;
      inherit jev;
    };
in
buildPackages
