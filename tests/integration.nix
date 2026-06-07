# tests/integration.nix
{ pkgs, self, check }:
let
  ast   = self.lib.ast;
  types = self.lib.types;

  program = ast.module {
    body = [
      (ast.defun {
        name    = "add";
        args    = [{ name = "a"; type = types.int; } { name = "b"; type = types.int; }];
        returns = types.int;
        body    = [(ast.return_ (ast.binop "+" (ast.var "a") (ast.var "b")))];
      })
    ];
  };

  results = self.lib.renderAll {
    generators = [
      (self.generators.python     { inherit (pkgs) lib; pkgs = pkgs; ast = ast; types = types; })
      (self.generators.typescript { inherit (pkgs) lib; pkgs = pkgs; ast = ast; types = types; })
    ];
    inherit program;
  };
in {
  integration-renders-python = check "integration-renders-python"
    results.python
    "def add(a: int, b: int) -> int:\n    return (a + b)";

  integration-renders-typescript = check "integration-renders-typescript"
    results.typescript
    "function add(a: number, b: number): number {\n    return (a + b);\n}";

  integration-same-ast = check "integration-same-ast"
    (toString (builtins.length (builtins.attrNames results)))
    "2";
}
