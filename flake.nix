{
  description = "Virtual audio devices and an echo-cancelling bridge for macOS";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";

  outputs = { self, nixpkgs }:
    let
      systems = [ "aarch64-darwin" "x86_64-darwin" ];
      triples = { aarch64-darwin = "aarch64-apple-darwin"; };
      release = builtins.fromJSON (builtins.readFile ./nix/release.json);
      forAll = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
    in
    {
      packages = forAll (pkgs:
        let
          meta = {
            description = "Virtual audio devices and an echo-cancelling bridge for macOS";
            license = pkgs.lib.licenses.gpl3Plus;
            platforms = systems;
            mainProgram = "audioctl";
          };
          triple = triples.${pkgs.stdenv.hostPlatform.system} or null;
          hash = if triple == null then null else release.hashes.${triple} or null;
          source = pkgs.rustPlatform.buildRustPackage {
            pname = "audioctl";
            version = (builtins.fromTOML (builtins.readFile ./Cargo.toml)).workspace.package.version;
            src = self;
            cargoLock.lockFile = ./Cargo.lock;
            cargoBuildFlags = [ "--workspace" ];
            CODESIGN = "/usr/bin/codesign";
            DRIVER_ARCHS = if pkgs.stdenv.hostPlatform.isAarch64 then "arm64" else "x86_64";
            doCheck = false;
            inherit meta;
          };
          released = pkgs.stdenvNoCC.mkDerivation {
            pname = "audioctl";
            inherit (release) version;
            src = pkgs.fetchurl {
              url = "https://github.com/priyanshujain/audioctl/releases/download/v${release.version}/audioctl-${release.version}-${triple}.tar.gz";
              inherit hash;
            };
            sourceRoot = ".";
            dontStrip = true;
            dontFixup = true;
            installPhase = ''
              install -Dm755 audioctl audioctl-ui -t $out/bin
            '';
            inherit meta;
          };
        in
        {
          default = if hash != null then released else source;
          audioctl-source = source;
        });
    };
}
