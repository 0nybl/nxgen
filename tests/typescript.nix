# tests/typescript.nix
{ pkgs, ast, types, ts, check }:
{
  ts-type-int      = check "ts-type-int"      (ts.renderType types.int)       "number";
  ts-type-float    = check "ts-type-float"    (ts.renderType types.float)     "number";
  ts-type-str      = check "ts-type-str"      (ts.renderType types.str)       "string";
  ts-type-bool     = check "ts-type-bool"     (ts.renderType types.bool)      "boolean";
  ts-type-null     = check "ts-type-null"     (ts.renderType types.null)      "null";
  ts-type-any      = check "ts-type-any"      (ts.renderType types.any)       "any";
  ts-type-list     = check "ts-type-list"     (ts.renderType (types.list types.int)) "number[]";
  ts-type-dict     = check "ts-type-dict"     (ts.renderType (types.dict types.str types.int)) "Record<string, number>";
  ts-type-optional = check "ts-type-optional" (ts.renderType (types.optional types.str)) "string | undefined";
  ts-type-union    = check "ts-type-union"    (ts.renderType (types.union [types.int types.str])) "number | string";
  ts-type-custom   = check "ts-type-custom"   (ts.renderType (types.custom "User")) "User";

  ts-expr-int     = check "ts-expr-int"     (ts.render (ast.int 42))                    "42";
  ts-expr-float   = check "ts-expr-float"   (ts.render (ast.float 3.14))               "3.14";
  ts-expr-str     = check "ts-expr-str"     (ts.render (ast.str "hi"))                 ''"hi"'';
  ts-expr-bool-t  = check "ts-expr-bool-t"  (ts.render (ast.bool true))               "true";
  ts-expr-bool-f  = check "ts-expr-bool-f"  (ts.render (ast.bool false))              "false";
  ts-expr-null    = check "ts-expr-null"    (ts.render ast.null)                       "null";
  ts-expr-list    = check "ts-expr-list"    (ts.render (ast.list [(ast.int 1) (ast.int 2)])) "[1, 2]";
  ts-expr-var     = check "ts-expr-var"     (ts.render (ast.var "x"))                 "x";
  ts-expr-binop   = check "ts-expr-binop"   (ts.render (ast.binop "+" (ast.int 1) (ast.int 2))) "(1 + 2)";
  ts-expr-call    = check "ts-expr-call"    (ts.render (ast.call (ast.var "f") [(ast.int 1)])) "f(1)";
  ts-expr-attr    = check "ts-expr-attr"    (ts.render (ast.attr (ast.var "obj") "field")) "obj.field";
  ts-expr-index   = check "ts-expr-index"   (ts.render (ast.index (ast.var "xs") (ast.int 0))) "xs[0]";
  ts-expr-ternary = check "ts-expr-ternary"
    (ts.render (ast.ternary (ast.var "ok") (ast.int 1) (ast.int 0)))
    "ok ? 1 : 0";
  ts-expr-lambda  = check "ts-expr-lambda"
    (ts.render (ast.lambda [{ name = "x"; }] (ast.binop "*" (ast.var "x") (ast.int 2))))
    "(x) => (x * 2)";

  ts-stmt-let = check "ts-stmt-let"
    (ts.render (ast.let_ "x" (ast.int 1)))
    "let x = 1;";

  ts-stmt-assign = check "ts-stmt-assign"
    (ts.render (ast.assign "x" (ast.int 1)))
    "x = 1;";

  ts-stmt-return = check "ts-stmt-return"
    (ts.render (ast.return_ (ast.var "x")))
    "return x;";

  ts-stmt-expr = check "ts-stmt-expr"
    (ts.render (ast.expr (ast.call (ast.var "console.log") [(ast.str "hi")])))
    ''console.log("hi");'';

  ts-stmt-throw = check "ts-stmt-throw"
    (ts.render (ast.throw_ (ast.call (ast.var "Error") [(ast.str "bad")])))
    ''throw Error("bad");'';

  ts-stmt-if = check "ts-stmt-if"
    (ts.render (ast.if_ (ast.var "x") [(ast.return_ (ast.int 1))] []))
    "if (x) {\n    return 1;\n}";

  ts-stmt-if-else = check "ts-stmt-if-else"
    (ts.render (ast.if_ (ast.var "x") [(ast.return_ (ast.int 1))] [(ast.return_ (ast.int 0))]))
    "if (x) {\n    return 1;\n} else {\n    return 0;\n}";

  ts-stmt-for = check "ts-stmt-for"
    (ts.render (ast.for_ "i" (ast.var "xs") [(ast.expr (ast.call (ast.var "f") [(ast.var "i")]))]))
    "for (const i of xs) {\n    f(i);\n}";

  ts-stmt-while = check "ts-stmt-while"
    (ts.render (ast.while_ (ast.var "running") [(ast.expr (ast.call (ast.var "tick") []))]))
    "while (running) {\n    tick();\n}";

  ts-mod-defun = check "ts-mod-defun"
    (ts.render (ast.defun {
      name = "add";
      args = [{ name = "a"; type = types.int; } { name = "b"; type = types.int; }];
      returns = types.int;
      body = [(ast.return_ (ast.binop "+" (ast.var "a") (ast.var "b")))];
    }))
    "function add(a: number, b: number): number {\n    return (a + b);\n}";

  ts-mod-interface = check "ts-mod-interface"
    (ts.render (ast.class_ {
      name = "Point";
      fields = [
        { name = "x"; type = types.float; }
        { name = "y"; type = types.float; }
      ];
    }))
    "interface Point {\n    x: number;\n    y: number;\n}";

  ts-mod-interface-optional = check "ts-mod-interface-optional"
    (ts.render (ast.class_ {
      name = "Config";
      fields = [{ name = "debug"; type = types.optional types.bool; }];
    }))
    "interface Config {\n    debug: boolean | undefined;\n}";

  ts-mod-module = check "ts-mod-module"
    (ts.render (ast.module {
      imports = [{ from = "./types"; names = ["User"]; }];
      body = [
        (ast.defun {
          name = "greet";
          args = [{ name = "name"; type = types.str; }];
          returns = types.str;
          body = [(ast.return_ (ast.str "hello"))];
        })
      ];
    }))
    "import { User } from \"./types\";\n\nfunction greet(name: string): string {\n    return \"hello\";\n}";
}
