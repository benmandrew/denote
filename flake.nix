{
  description = "Development and test environment for denote";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

  outputs = { self, nixpkgs }:
    let
      systems = [ "aarch64-darwin" "x86_64-darwin" "aarch64-linux" "x86_64-linux" ];
      forAll = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
    in
    {
      packages = forAll (pkgs: rec {
        # MathCAT's command-line tool, which reads MathML aloud. Built from the
        # crates.io release without `include-zip`: that build cannot find its rules.
        mathcat = pkgs.rustPlatform.buildRustPackage rec {
          pname = "mathcat";
          version = "0.7.8";
          src = pkgs.fetchCrate {
            inherit pname version;
            hash = "sha256-TX39xlUJ/ntYi/7tGuvHxXsdONDVNIcOC2qSyPRinq0=";
          };
          cargoHash = "sha256-x/D3H/icoX7wWKPiUSNr205+DNHvkkRNW+zzVWPiVgs=";
          cargoBuildFlags = [ "--bin" "mathml2text" ];
          doCheck = false;
        };

        # The speech rules the expected outputs in tests/speech were made with.
        mathcat-rules = pkgs.fetchFromGitHub {
          owner = "daisy";
          repo = "MathCAT";
          rev = "v0.7.7";
          sparseCheckout = [ "Rules" ];
          hash = "sha256-WsdJRZsvnCmEitEt3a9n59a2Z+ZrWmId9xxEW9Sc4MQ=";
        };

        python = pkgs.python3.withPackages (ps: [ ps.hypothesis ]);
      });

      devShells = forAll (pkgs:
        let p = self.packages.${pkgs.stdenv.hostPlatform.system}; in {
          default = pkgs.mkShell {
            packages = [ pkgs.typst p.python p.mathcat ];
            MATHCAT = "${p.mathcat}/bin/mathml2text";
            MATHCAT_RULES = "${p.mathcat-rules}/Rules";
          };
        });
    };
}
