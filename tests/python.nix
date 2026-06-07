# tests/python.nix
{ pkgs, ast, types, py, check }:
{
  py-type-int      = check "py-type-int"      (py.renderType types.int)       "int";
  py-type-float    = check "py-type-float"    (py.renderType types.float)     "float";
  py-type-str      = check "py-type-str"      (py.renderType types.str)       "str";
  py-type-bool     = check "py-type-bool"     (py.renderType types.bool)      "bool";
  py-type-any      = check "py-type-any"      (py.renderType types.any)       "Any";
  py-type-list     = check "py-type-list"     (py.renderType (types.list types.int))  "list[int]";
  py-type-dict     = check "py-type-dict"     (py.renderType (types.dict types.str types.int)) "dict[str, int]";
  py-type-optional = check "py-type-optional" (py.renderType (types.optional types.str)) "Optional[str]";
  py-type-union    = check "py-type-union"    (py.renderType (types.union [types.int types.str])) "int | str";
  py-type-custom   = check "py-type-custom"   (py.renderType (types.custom "MyClass")) "MyClass";

  py-expr-int-lit  = check "py-expr-int-lit"  (py.render (ast.int 42))           "42";
  py-expr-float    = check "py-expr-float"    (py.render (ast.float 3.14))       "3.14";
  py-expr-str-lit  = check "py-expr-str-lit"  (py.render (ast.str "hi"))         ''"hi"'';
  py-expr-bool-t   = check "py-expr-bool-t"   (py.render (ast.bool true))        "True";
  py-expr-bool-f   = check "py-expr-bool-f"   (py.render (ast.bool false))       "False";
  py-expr-null     = check "py-expr-null"     (py.render ast.null)               "None";
  py-expr-list     = check "py-expr-list"     (py.render (ast.list [(ast.int 1) (ast.int 2)])) "[1, 2]";
  py-expr-var      = check "py-expr-var"      (py.render (ast.var "x"))          "x";
  py-expr-binop    = check "py-expr-binop"    (py.render (ast.binop "+" (ast.int 1) (ast.int 2))) "(1 + 2)";
  py-expr-unop     = check "py-expr-unop"     (py.render (ast.unop "-" (ast.int 1)))              "(-1)";
  py-expr-call     = check "py-expr-call"     (py.render (ast.call (ast.var "f") [(ast.int 1) (ast.int 2)])) "f(1, 2)";
  py-expr-attr     = check "py-expr-attr"     (py.render (ast.attr (ast.var "obj") "field"))      "obj.field";
  py-expr-index    = check "py-expr-index"    (py.render (ast.index (ast.var "xs") (ast.int 0)))  "xs[0]";
  py-expr-ternary  = check "py-expr-ternary"
    (py.render (ast.ternary (ast.var "cond") (ast.int 1) (ast.int 2)))
    "1 if cond else 2";
  py-expr-lambda   = check "py-expr-lambda"
    (py.render (ast.lambda [{ name = "x"; } { name = "y"; }] (ast.binop "+" (ast.var "x") (ast.var "y"))))
    "lambda x, y: (x + y)";

  py-stmt-assign = check "py-stmt-assign"
    (py.render (ast.assign "x" (ast.int 1)))
    "x = 1";

  py-stmt-return = check "py-stmt-return"
    (py.render (ast.return_ (ast.var "x")))
    "return x";

  py-stmt-expr = check "py-stmt-expr"
    (py.render (ast.expr (ast.call (ast.var "print") [(ast.str "hi")])))
    ''print("hi")'';

  py-stmt-throw = check "py-stmt-throw"
    (py.render (ast.throw_ (ast.call (ast.var "ValueError") [(ast.str "bad")])))
    ''raise ValueError("bad")'';

  py-stmt-let = check "py-stmt-let"
    (py.render (ast.let_ "x" (ast.int 1)))
    "x = 1";

  py-stmt-if = check "py-stmt-if"
    (py.render (ast.if_ (ast.var "x") [(ast.return_ (ast.int 1))] []))
    "if x:\n    return 1";

  py-stmt-if-binop = check "py-stmt-if-binop"
    (py.render (ast.if_ (ast.binop ">" (ast.var "n") (ast.int 0)) [(ast.return_ (ast.int 1))] []))
    "if n > 0:\n    return 1";

  py-stmt-if-else = check "py-stmt-if-else"
    (py.render (ast.if_ (ast.var "x") [(ast.return_ (ast.int 1))] [(ast.return_ (ast.int 0))]))
    "if x:\n    return 1\nelse:\n    return 0";

  py-stmt-for = check "py-stmt-for"
    (py.render (ast.for_ "i" (ast.var "xs") [(ast.expr (ast.call (ast.var "print") [(ast.var "i")]))]))
    "for i in xs:\n    print(i)";

  py-stmt-while = check "py-stmt-while"
    (py.render (ast.while_ (ast.var "running") [(ast.expr (ast.call (ast.var "tick") []))]))
    "while running:\n    tick()";

  py-mod-defun-simple = check "py-mod-defun-simple"
    (py.render (ast.defun {
      name = "add";
      args = [{ name = "a"; type = types.int; } { name = "b"; type = types.int; }];
      returns = types.int;
      body = [(ast.return_ (ast.binop "+" (ast.var "a") (ast.var "b")))];
    }))
    "def add(a: int, b: int) -> int:\n    return (a + b)";

  py-mod-class-fields = check "py-mod-class-fields"
    (py.render (ast.class_ {
      name = "Point";
      fields = [
        { name = "x"; type = types.float; }
        { name = "y"; type = types.float; }
      ];
    }))
    "@dataclass\nclass Point:\n    x: float\n    y: float";

  py-mod-class-with-default = check "py-mod-class-with-default"
    (py.render (ast.class_ {
      name = "Config";
      fields = [{ name = "debug"; type = types.bool; default = ast.bool false; }];
    }))
    "@dataclass\nclass Config:\n    debug: bool = False";

  py-mod-module = check "py-mod-module"
    (py.render (ast.module {
      body = [
        (ast.class_ {
          name = "Point";
          fields = [{ name = "x"; type = types.int; }];
        })
      ];
    }))
    "from dataclasses import dataclass\n\n@dataclass\nclass Point:\n    x: int";

  py-mod-module-extra-import = check "py-mod-module-extra-import"
    (py.render (ast.module {
      imports = [{ from = "typing"; names = ["List"]; }];
      body = [
        (ast.class_ {
          name = "Items";
          fields = [{ name = "xs"; type = types.list types.str; }];
        })
      ];
    }))
    "from dataclasses import dataclass\nfrom typing import List\n\n@dataclass\nclass Items:\n    xs: list[str]";
}
