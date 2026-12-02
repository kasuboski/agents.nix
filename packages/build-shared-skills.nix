{
  pkgs,
  skills,
  forCodex,
}:
let
  # These skills require Pi's session logs or agent tool.
  piOnly = [
    "pi-usage"
    "using-agents"
  ];
  standalone = removeAttrs skills (piOnly ++ [ "mattpocock" ]);
in
pkgs.runCommand "agents-nix-skills" { } ''
  bundle="$out/.claude/skills"
  mkdir -p "$bundle"
  ${pkgs.lib.concatStringsSep "\n" (
    pkgs.lib.mapAttrsToList (name: path: ''ln -s "${path}" "$bundle/${name}"'') standalone
  )}

  # Flatten the upstream buckets into individually discoverable skill folders.
  for manifest in ${skills.mattpocock}/*/*/SKILL.md; do
    source="''${manifest%/*}"
    name="''${source##*/}"
    ${pkgs.lib.optionalString forCodex ''
      # This skill launches a Claude Code background session via the Claude CLI.
      if [[ "$name" == claude-handoff ]]; then continue; fi
    ''}
    ln -s -- "$source" "$bundle/$name"
  done
''
