pkgs:
let
  src = ../skills;
  names = builtins.attrNames (builtins.readDir src);
in
pkgs.lib.genAttrs names (
  name:
  pkgs.runCommand "agent-skill-${name}" { } ''
    cp -r "${src + "/${name}"}" "$out"
  ''
)
