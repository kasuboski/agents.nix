{
  description = "Personal AI coding agent wrappers with sops secrets and microsandbox sandboxing";

  nixConfig = {
    extra-substituters = [ "https://cache.numtide.com" ];
    extra-trusted-public-keys = [
      "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
    ];
  };

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

    systems.url = "github:nix-systems/default";

    # AI agent packages (pi, claude-code, codex, gemini-cli, etc.)
    llm-agents = {
      url = "github:numtide/llm-agents.nix";
    };

    # Microsandbox CLI for VM-based sandboxing
    # Not available on x86_64-darwin
    microsandbox-flake = {
      url = "github:kasuboski/microsandbox-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      systems,
      llm-agents,
      microsandbox-flake,
    }:
    let
      # ── Platform matrix ───────────────────────────────────────────────
      allSystems = import systems;

      # microsandbox only supports these (no x86_64-darwin)
      sandboxSystems = [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
      ];

      # The upstream llm-agents flake does not publish packages for every
      # nix-systems platform (currently, x86_64-darwin is absent).
      agentSystems = builtins.filter (system: builtins.hasAttr system llm-agents.packages) allSystems;

      forEachSystem = nixpkgs.lib.genAttrs;
      buildPackages = import ./packages {
        inherit
          self
          nixpkgs
          llm-agents
          microsandbox-flake
          sandboxSystems
          ;
      };

      # Build apps from packages (for `nix run`)
      mkAppsFromPackages =
        packages:
        nixpkgs.lib.mapAttrs (name: pkg: {
          type = "app";
          program = "${pkg}/bin/${pkg.meta.mainProgram or name}";
        }) packages;

    in
    {
      # ── Packages (for `nix build`) ────────────────────────────────────
      packages = forEachSystem agentSystems (
        system:
        let
          agentPackages = buildPackages system;
        in
        agentPackages
        // {
          default = self.packages.${system}.pi;
        }
      );

      # ── Apps (for `nix run`) ─────────────────────────────────────────
      apps = forEachSystem agentSystems (
        system:
        (mkAppsFromPackages (removeAttrs self.packages.${system} [ "default" ]))
        // {
          default = self.apps.${system}.pi;
        }
      );

      # ── Dev Shell ────────────────────────────────────────────────────
      devShells = forEachSystem allSystems (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in
        {
          default = pkgs.mkShell {
            packages = with pkgs; [
              sops
              ssh-to-age
              jq
              nixfmt-tree
            ];

            shellHook = ''
              echo "AI agents dev shell"
              echo ""
              echo "  sops -e secrets/personal.json > secrets/personal.enc.json  # encrypt"
              echo "  sops -d secrets/personal.enc.json                          # decrypt"
              echo "  sops secrets/personal.enc.json                             # edit interactively"
              echo ""
              echo "  ssh-to-age -i ~/.ssh/id_ed25519.pub                       # show age public key"
            '';
          };
        }
      );

      # ── Formatter (nix fmt) ──────────────────────────────────────────
      formatter = forEachSystem allSystems (system: nixpkgs.legacyPackages.${system}.nixfmt-tree);

      # ── Overlays ─────────────────────────────────────────────────────
      overlays.default =
        final: prev:
        let
          system = final.stdenv.hostPlatform.system;
          systemPackages = self.packages.${system} or { };
        in
        if builtins.elem system allSystems then
          nixpkgs.lib.mapAttrs' (name: pkg: {
            name = "ai-${name}";
            value = pkg;
          }) systemPackages
        else
          { };
    };
}
