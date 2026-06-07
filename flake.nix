{
  description = "Universal Nix AST to multi-language code generator";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = { self, nixpkgs }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" "x86_64-darwin" "aarch64-darwin" ];
      forAllSystems = nixpkgs.lib.genAttrs systems;
    in {
      lib = {
        ast   = import ./lib/ast.nix;
        types = import ./lib/types.nix;

        renderAll = { generators, program }:
          builtins.listToAttrs (map (gen: {
            name  = gen.name;
            value = gen.render program;
          }) generators);
      };

      generators = {
        python     = import ./generators/python;
        typescript = import ./generators/typescript;
      };

      devShells = forAllSystems (system:
        let pkgs = nixpkgs.legacyPackages.${system};
        in {
          default = pkgs.mkShell {
            packages = [ pkgs.nixfmt-rfc-style ];
          };
        });

      checks = forAllSystems (system:
        let pkgs = nixpkgs.legacyPackages.${system};
        in import ./tests { inherit pkgs self; });
    };
}
