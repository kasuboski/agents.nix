# Pinned upstream Jev CLI release binaries.
{ pkgs, system }:
let
  version = "0.2.1";
  targets = {
    "x86_64-linux" = {
      target = "x86_64-unknown-linux-musl";
      hash = "sha256-ui8dg8UYyH2wWUkp/ShwewMOgevUrIsmyReHak2WIc0=";
    };
    "aarch64-linux" = {
      target = "aarch64-unknown-linux-musl";
      hash = "sha256-GqLAwFbNBvZvM1C1j+04XsX4Co8P2rCu+qeUOkk1m9w=";
    };
    "x86_64-darwin" = {
      target = "x86_64-apple-darwin";
      hash = "sha256-kLVfnzd0cPuEmVQzE8iC7xk4VbOp6SuhAOmeAlGGqvk=";
    };
    "aarch64-darwin" = {
      target = "aarch64-apple-darwin";
      hash = "sha256-UDnS/bSVyI7OWpt4p/1sV7PvtLpYYQ9rhi5SeZqN+NM=";
    };
  };
  target = targets.${system} or (throw "jev is not available for ${system}");
  archive = "jev-${version}-${target.target}.tar.gz";
in
pkgs.stdenvNoCC.mkDerivation {
  pname = "jev";
  inherit version;
  src = pkgs.fetchurl {
    url = "https://github.com/shaharia-lab/jev-cli/releases/download/v${version}/${archive}";
    inherit (target) hash;
  };
  nativeBuildInputs = [ pkgs.gnutar ];
  dontUnpack = true;
  installPhase = ''
    runHook preInstall
    mkdir -p "$out/bin" "$out/share/jev"
    tar -xzf "$src" -C "$out/share/jev" --strip-components=1
    install -m755 "$out/share/jev/jev" "$out/bin/jev"
    runHook postInstall
  '';
  meta = {
    description = "Command-line tool for asking typed questions with Jev";
    homepage = "https://github.com/shaharia-lab/jev-cli";
    license = with pkgs.lib.licenses; [
      mit
      asl20
    ];
    mainProgram = "jev";
    platforms = builtins.attrNames targets;
    sourceProvenance = [ pkgs.lib.sourceTypes.binaryNativeCode ];
  };
}
