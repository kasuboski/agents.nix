pkgs:
{
  agent ? "claude",
}:
let
  src = ../skills;
  names = builtins.attrNames (builtins.readDir src);
in
pkgs.lib.genAttrs names (
  name:
  let
    adapt = name == "mattpocock" && agent != "claude";
  in
  pkgs.runCommand "agent-skill-${name}${pkgs.lib.optionalString adapt "-${agent}"}" { } ''
    cp -r "${src + "/${name}"}" "$out"
    ${pkgs.lib.optionalString adapt ''
      chmod -R u+w "$out"
      bash ${../scripts/adapt-mattpocock-skills.sh} ${pkgs.lib.escapeShellArg agent} "$out"
    ''}
  ''
)
