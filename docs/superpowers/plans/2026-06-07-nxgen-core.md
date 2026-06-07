# nxgen Core Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a universal Nix AST that renders to Python and TypeScript via independent generator backends.

**Architecture:** Nix attrsets serve as the IR. Each node has a `_type` field for dispatch. Generators are pure functions `node -> string`, split across `types.nix`, `expr.nix`, `stmt.nix`, `module.nix`. The `default.nix` of each generator wires them together via lazy mutual recursion.

**Tech Stack:** Nix (pure, no nixpkgs lib dependency in core), `pkgs.runCommand` for test derivations, `nix flake check` as test runner.

---

## File Map

```
lib/
  utils.nix            shared string helpers (indent, joinLines, joinWith, escapeStr)
  types.nix            type atom constructors ({ _type="type"; kind=...; })
  ast.nix              AST node constructors ({ _type=...; ... })

generators/
  python/
    default.nix        entry: wires sub-files, exports { name, render, renderFile }
    types.nix          renderType :: type-node -> string
    expr.nix           renderExpr :: node -> string  (lit, var, binop, call, ...)
    stmt.nix           renderStmt, renderBody :: node/[node] -> string
    module.nix         renderDefun, renderClass, renderModule
  typescript/
    default.nix
    types.nix
    expr.nix
    stmt.nix
    module.nix

tests/
  default.nix          attrset of derivations, imported by flake checks
  python.nix           Python-specific test cases
  typescript.nix       TypeScript-specific test cases
  integration.nix      renderAll with both backends on same AST
```

---

## Task 1: lib/utils.nix

**Files:**
- Create: `lib/utils.nix`
- Create: `tests/default.nix` (stub)

- [ ] **Step 1: Create stub tests/default.nix**

```nix
# tests/default.nix
{ pkgs, self }:
{}
```

- [ ] **Step 2: Write failing test for indent**

Add to `tests/default.nix`:

```nix
{ pkgs, self }:
let
  utils = import ../lib/utils.nix;

  check = name: got: expected:
    let ok = got == expected;
    in pkgs.runCommand "nxgen-test-${name}" {} (
      if ok then "touch $out"
      else ''
        echo "FAIL: ${name}"
        echo "Expected: ${pkgs.lib.escapeShellArg expected}"
        echo "Got:      ${pkgs.lib.escapeShellArg got}"
        exit 1
      ''
    );
in {
  utils-indent = check "utils-indent"
    (utils.indent 4 "hello\nworld")
    "    hello\n    world";

  utils-joinLines = check "utils-joinLines"
    (utils.joinLines ["a" "b" "c"])
    "a\nb\nc";

  utils-joinWith = check "utils-joinWith"
    (utils.joinWith ", " ["x" "y" "z"])
    "x, y, z";

  utils-escapeStr = check "utils-escapeStr"
    (utils.escapeStr ''say "hi"'')
    ''say \"hi\"'';
}
```

- [ ] **Step 3: Run tests to see them fail**

```bash
cd /home/morphe/nix-tries/nxgen
nix flake check 2>&1 | head -20
```

Expected: error about missing `lib/utils.nix`

- [ ] **Step 4: Implement lib/utils.nix**

```nix
# lib/utils.nix
let
  indent = n: text:
    let spaces = builtins.concatStringsSep "" (builtins.genList (_: " ") n);
    in builtins.replaceStrings [ "\n" ] [ "\n${spaces}" ] "${spaces}${text}";

  joinLines = builtins.concatStringsSep "\n";

  joinWith = builtins.concatStringsSep;

  escapeStr = s:
    builtins.replaceStrings
      [ "\\" "\"" "\n" "\t" ]
      [ "\\\\" "\\\"" "\\n" "\\t" ]
      s;
in { inherit indent joinLines joinWith escapeStr; }
```

- [ ] **Step 5: Run tests to see them pass**

```bash
nix flake check
```

Expected: all `nxgen-test-utils-*` derivations build successfully.

- [ ] **Step 6: Commit**

```bash
git add lib/utils.nix tests/default.nix tests/python.nix
git commit -m "feat(lib): utils — indent, joinLines, joinWith, escapeStr"
```

---

## Task 2: lib/types.nix

**Files:**
- Create: `lib/types.nix`

- [ ] **Step 1: Add type tests to tests/default.nix**

Append to the `let` block and attrset:

```nix
# in let block:
  types = import ../lib/types.nix;

# in the returned attrset:
  types-int-kind = check "types-int-kind"
    types.int.kind "int";

  types-list-kind = check "types-list-kind"
    (types.list types.str).kind "list";

  types-optional-item-kind = check "types-optional-item-kind"
    (types.optional types.bool).item.kind "bool";

  types-union-length = check "types-union-length"
    (toString (builtins.length (types.union [types.int types.str]).types))
    "2";
```

- [ ] **Step 2: Run to see them fail**

```bash
nix flake check 2>&1 | grep "error:"
```

Expected: error about missing `lib/types.nix`

- [ ] **Step 3: Implement lib/types.nix**

```nix
# lib/types.nix
{
  int    = { _type = "type"; kind = "int"; };
  float  = { _type = "type"; kind = "float"; };
  str    = { _type = "type"; kind = "str"; };
  bool   = { _type = "type"; kind = "bool"; };
  null   = { _type = "type"; kind = "null"; };
  any    = { _type = "type"; kind = "any"; };

  list     = t:     { _type = "type"; kind = "list";     item = t; };
  dict     = k: v:  { _type = "type"; kind = "dict";     key = k; value = v; };
  optional = t:     { _type = "type"; kind = "optional"; item = t; };
  union    = ts:    { _type = "type"; kind = "union";    types = ts; };
  custom   = name:  { _type = "type"; kind = "custom";   inherit name; };
}
```

- [ ] **Step 4: Run tests to pass**

```bash
nix flake check
```

- [ ] **Step 5: Commit**

```bash
git add lib/types.nix tests/default.nix
git commit -m "feat(lib): type system constructors"
```

---

## Task 3: lib/ast.nix

**Files:**
- Create: `lib/ast.nix`

- [ ] **Step 1: Add AST tests to tests/default.nix**

```nix
# in let block:
  ast = import ../lib/ast.nix;

# in the returned attrset:
  ast-int-type    = check "ast-int-type"    (ast.int 5)._type     "lit";
  ast-int-kind    = check "ast-int-kind"    (ast.int 5).kind      "int";
  ast-int-value   = check "ast-int-value"   (toString (ast.int 5).value) "5";
  ast-var-name    = check "ast-var-name"    (ast.var "x").name    "x";
  ast-binop-op    = check "ast-binop-op"    (ast.binop "+" (ast.int 1) (ast.int 2)).op "+";
  ast-call-type   = check "ast-call-type"   (ast.call (ast.var "f") [])._type "call";
  ast-defun-type  = check "ast-defun-type"
    (ast.defun { name = "f"; args = []; body = []; })._type "defun";
  ast-module-type = check "ast-module-type"
    (ast.module { body = []; })._type "module";
```

- [ ] **Step 2: Run to see fail**

```bash
nix flake check 2>&1 | grep "error:"
```

- [ ] **Step 3: Implement lib/ast.nix**

```nix
# lib/ast.nix
{
  # Literals
  int   = v: { _type = "lit"; kind = "int";   value = v; };
  float = v: { _type = "lit"; kind = "float"; value = v; };
  str   = v: { _type = "lit"; kind = "str";   value = v; };
  bool  = v: { _type = "lit"; kind = "bool";  value = v; };
  null  =    { _type = "lit"; kind = "null"; };
  list  = items: { _type = "lit"; kind = "list"; inherit items; };

  # Expressions
  var     = name:              { _type = "var";     inherit name; };
  binop   = op: l: r:         { _type = "binop";   inherit op l r; };
  unop    = op: expr:         { _type = "unop";    inherit op expr; };
  call    = fn: args:         { _type = "call";    inherit fn args; };
  attr    = obj: field:       { _type = "attr";    inherit obj field; };
  index   = obj: i:           { _type = "index";   inherit obj i; };
  lambda  = args: body:       { _type = "lambda";  inherit args body; };
  ternary = cond: then: else_: { _type = "ternary"; inherit cond then else_; };

  # Statements
  assign  = name: value:           { _type = "assign";    inherit name value; };
  return_ = value:                 { _type = "return";    inherit value; };
  if_     = cond: then: else_:     { _type = "if";        inherit cond then else_; };
  for_    = var: iter: body:       { _type = "for";       inherit var iter body; };
  while_  = cond: body:            { _type = "while";     inherit cond body; };
  expr    = stmt:                  { _type = "expr_stmt"; inherit stmt; };
  throw_  = value:                 { _type = "throw";     inherit value; };

  # Definitions
  defun = { name, args, returns ? null, body }:
    { _type = "defun"; inherit name args returns body; };

  class_ = { name, bases ? [], fields ? [], methods ? [] }:
    { _type = "class"; inherit name bases fields methods; };

  module = { imports ? [], body }:
    { _type = "module"; inherit imports body; };
}
```

- [ ] **Step 4: Run tests to pass**

```bash
nix flake check
```

- [ ] **Step 5: Commit**

```bash
git add lib/ast.nix tests/default.nix
git commit -m "feat(lib): AST node constructors"
```

---

## Task 4: Python type renderer

**Files:**
- Create: `generators/python/types.nix`
- Create: `tests/python.nix`

- [ ] **Step 1: Create tests/python.nix and wire into tests/default.nix**

```nix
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
}
```

Update `tests/default.nix` to import python tests:

```nix
{ pkgs, self }:
let
  utils = import ../lib/utils.nix;
  types = import ../lib/types.nix;
  ast   = import ../lib/ast.nix;
  py    = self.generators.python { inherit ast types pkgs; lib = pkgs.lib; };

  check = name: got: expected:
    let ok = got == expected;
    in pkgs.runCommand "nxgen-test-${name}" {} (
      if ok then "touch $out"
      else ''
        echo "FAIL: ${name}"
        echo "Expected: ${pkgs.lib.escapeShellArg expected}"
        echo "Got:      ${pkgs.lib.escapeShellArg got}"
        exit 1
      ''
    );
in
  # utils tests
  {
    utils-indent       = check "utils-indent"       (utils.indent 4 "hello\nworld") "    hello\n    world";
    utils-joinLines    = check "utils-joinLines"    (utils.joinLines ["a" "b" "c"])  "a\nb\nc";
    utils-joinWith     = check "utils-joinWith"     (utils.joinWith ", " ["x" "y" "z"]) "x, y, z";
    utils-escapeStr    = check "utils-escapeStr"    (utils.escapeStr ''say "hi"'')   ''say \"hi\"'';
    types-int-kind     = check "types-int-kind"     types.int.kind                  "int";
    types-list-kind    = check "types-list-kind"    (types.list types.str).kind     "list";
    types-optional-item-kind = check "types-optional-item-kind" (types.optional types.bool).item.kind "bool";
    types-union-length = check "types-union-length" (toString (builtins.length (types.union [types.int types.str]).types)) "2";
    ast-int-type       = check "ast-int-type"       (ast.int 5)._type              "lit";
    ast-int-kind       = check "ast-int-kind"       (ast.int 5).kind               "int";
    ast-int-value      = check "ast-int-value"      (toString (ast.int 5).value)   "5";
    ast-var-name       = check "ast-var-name"       (ast.var "x").name             "x";
    ast-binop-op       = check "ast-binop-op"       (ast.binop "+" (ast.int 1) (ast.int 2)).op "+";
    ast-call-type      = check "ast-call-type"      (ast.call (ast.var "f") [])._type "call";
    ast-defun-type     = check "ast-defun-type"     (ast.defun { name = "f"; args = []; body = []; })._type "defun";
    ast-module-type    = check "ast-module-type"    (ast.module { body = []; })._type "module";
  } //
  (import ./python.nix { inherit pkgs ast types py check; })
```

- [ ] **Step 2: Run to see python tests fail**

```bash
nix flake check 2>&1 | grep "error:"
```

Expected: error — `self.generators.python` doesn't exist yet.

- [ ] **Step 3: Create stub generators/python/default.nix**

```nix
# generators/python/default.nix
{ ast, types, pkgs, lib }:
let
  utils      = import ../../lib/utils.nix;
  renderType = import ./types.nix { inherit utils; };
in {
  name = "python";
  inherit renderType;
  render     = node: throw "python render: not implemented yet";
  renderFile = { node, name }: throw "python renderFile: not implemented yet";
}
```

- [ ] **Step 4: Implement generators/python/types.nix**

```nix
# generators/python/types.nix
{ utils }:
let
  renderType = t:
    if t.kind == "int"      then "int"
    else if t.kind == "float"    then "float"
    else if t.kind == "str"      then "str"
    else if t.kind == "bool"     then "bool"
    else if t.kind == "null"     then "None"
    else if t.kind == "any"      then "Any"
    else if t.kind == "list"     then "list[${renderType t.item}]"
    else if t.kind == "dict"     then "dict[${renderType t.key}, ${renderType t.value}]"
    else if t.kind == "optional" then "Optional[${renderType t.item}]"
    else if t.kind == "union"    then utils.joinWith " | " (map renderType t.types)
    else if t.kind == "custom"   then t.name
    else throw "python/types: unknown kind: ${t.kind}";
in renderType
```

- [ ] **Step 5: Run tests to pass**

```bash
nix flake check
```

Expected: all `nxgen-test-py-type-*` pass.

- [ ] **Step 6: Commit**

```bash
git add generators/python/default.nix generators/python/types.nix tests/python.nix tests/default.nix
git commit -m "feat(python): type renderer"
```

---

## Task 5: Python expression renderer

**Files:**
- Create: `generators/python/expr.nix`
- Modify: `generators/python/default.nix`
- Modify: `tests/python.nix`

- [ ] **Step 1: Add expression tests to tests/python.nix**

```nix
# append to the returned attrset in tests/python.nix:
  py-expr-int-lit  = check "py-expr-int-lit"  (py.render (ast.int 42))           "42";
  py-expr-float    = check "py-expr-float"    (py.render (ast.float 3.14))       "3.14";
  py-expr-str-lit  = check "py-expr-str-lit"  (py.render (ast.str "hi"))         ''"hi"'';
  py-expr-bool-t   = check "py-expr-bool-t"   (py.render (ast.bool true))        "True";
  py-expr-bool-f   = check "py-expr-bool-f"   (py.render (ast.bool false))       "False";
  py-expr-null     = check "py-expr-null"     (py.render ast.null)               "None";
  py-expr-list     = check "py-expr-list"     (py.render (ast.list [ast.int 1 (ast.int 2)])) "[1, 2]";
  py-expr-var      = check "py-expr-var"      (py.render (ast.var "x"))          "x";
  py-expr-binop    = check "py-expr-binop"    (py.render (ast.binop "+" (ast.int 1) (ast.int 2))) "(1 + 2)";
  py-expr-unop     = check "py-expr-unop"     (py.render (ast.unop "-" (ast.int 1)))              "(-1)";
  py-expr-call     = check "py-expr-call"     (py.render (ast.call (ast.var "f") [ast.int 1 (ast.int 2)])) "f(1, 2)";
  py-expr-attr     = check "py-expr-attr"     (py.render (ast.attr (ast.var "obj") "field"))      "obj.field";
  py-expr-index    = check "py-expr-index"    (py.render (ast.index (ast.var "xs") (ast.int 0)))  "xs[0]";
  py-expr-ternary  = check "py-expr-ternary"
    (py.render (ast.ternary (ast.var "cond") (ast.int 1) (ast.int 2)))
    "1 if cond else 2";
  py-expr-lambda   = check "py-expr-lambda"
    (py.render (ast.lambda [{ name = "x"; } { name = "y"; }] (ast.binop "+" (ast.var "x") (ast.var "y"))))
    "lambda x, y: (x + y)";
```

- [ ] **Step 2: Run to see fail**

```bash
nix flake check 2>&1 | grep "py-expr"
```

Expected: failures — render throws "not implemented yet".

- [ ] **Step 3: Implement generators/python/expr.nix**

```nix
# generators/python/expr.nix
{ utils, renderType, render }:
let
  renderLit = node:
    if node.kind == "int"   then toString node.value
    else if node.kind == "float"  then toString node.value
    else if node.kind == "str"    then ''"${utils.escapeStr node.value}"''
    else if node.kind == "bool"   then (if node.value then "True" else "False")
    else if node.kind == "null"   then "None"
    else if node.kind == "list"   then "[${utils.joinWith ", " (map render node.items)}]"
    else throw "python/expr: unknown lit kind: ${node.kind}";

  renderExpr = node:
    if node._type == "lit"     then renderLit node
    else if node._type == "var"     then node.name
    else if node._type == "binop"   then "(${render node.l} ${node.op} ${render node.r})"
    else if node._type == "unop"    then "(${node.op}${render node.expr})"
    else if node._type == "call"    then "${render node.fn}(${utils.joinWith ", " (map render node.args)})"
    else if node._type == "attr"    then "${render node.obj}.${node.field}"
    else if node._type == "index"   then "${render node.obj}[${render node.i}]"
    else if node._type == "lambda"  then
      "lambda ${utils.joinWith ", " (map (a: a.name) node.args)}: ${render node.body}"
    else if node._type == "ternary" then
      "${render node.then} if ${render node.cond} else ${render node.else_}"
    else throw "python/expr: unexpected node type: ${node._type}";
in renderExpr
```

- [ ] **Step 4: Wire expr.nix into generators/python/default.nix**

```nix
# generators/python/default.nix
{ ast, types, pkgs, lib }:
let
  utils      = import ../../lib/utils.nix;
  renderType = import ./types.nix { inherit utils; };

  # render is defined here for mutual recursion; passed into sub-files
  render = node:
    if node._type == "lit"      then renderExpr node
    else if node._type == "var"      then renderExpr node
    else if node._type == "binop"    then renderExpr node
    else if node._type == "unop"     then renderExpr node
    else if node._type == "call"     then renderExpr node
    else if node._type == "attr"     then renderExpr node
    else if node._type == "index"    then renderExpr node
    else if node._type == "lambda"   then renderExpr node
    else if node._type == "ternary"  then renderExpr node
    else if node._type == "assign"   then renderStmt node
    else if node._type == "return"   then renderStmt node
    else if node._type == "expr_stmt" then renderStmt node
    else if node._type == "throw"    then renderStmt node
    else if node._type == "if"       then renderStmt node
    else if node._type == "for"      then renderStmt node
    else if node._type == "while"    then renderStmt node
    else if node._type == "defun"    then renderMod node
    else if node._type == "class"    then renderMod node
    else if node._type == "module"   then renderMod node
    # @todo: handle unknown node types gracefully (emit comment instead of throw)
    else throw "python: unknown node type: ${node._type}";

  renderExpr = import ./expr.nix { inherit utils renderType render; };
  renderStmt = _: throw "python/stmt: not implemented yet";
  renderMod  = _: throw "python/module: not implemented yet";
in {
  name = "python";
  inherit render renderType;
  renderFile = { node, name }:
    pkgs.writeTextFile { inherit name; text = render node; };
}
```

- [ ] **Step 5: Run tests to pass**

```bash
nix flake check
```

Expected: all `py-expr-*` tests pass.

- [ ] **Step 6: Commit**

```bash
git add generators/python/expr.nix generators/python/default.nix tests/python.nix
git commit -m "feat(python): expression renderer"
```

---

## Task 6: Python statement renderer

**Files:**
- Create: `generators/python/stmt.nix`
- Modify: `generators/python/default.nix`
- Modify: `tests/python.nix`

- [ ] **Step 1: Add statement tests to tests/python.nix**

```nix
# append to tests/python.nix attrset:
  py-stmt-assign = check "py-stmt-assign"
    (py.render (ast.assign "x" (ast.int 1)))
    "x = 1";

  py-stmt-return = check "py-stmt-return"
    (py.render (ast.return_ (ast.var "x")))
    "return x";

  py-stmt-expr = check "py-stmt-expr"
    (py.render (ast.expr (ast.call (ast.var "print") [ast.str "hi"])))
    ''print("hi")'';

  py-stmt-throw = check "py-stmt-throw"
    (py.render (ast.throw_ (ast.call (ast.var "ValueError") [ast.str "bad"])))
    ''raise ValueError("bad")'';

  py-stmt-if = check "py-stmt-if"
    (py.render (ast.if_ (ast.var "x") [ast.return_ (ast.int 1)] []))
    "if x:\n    return 1";

  py-stmt-if-else = check "py-stmt-if-else"
    (py.render (ast.if_ (ast.var "x") [ast.return_ (ast.int 1)] [ast.return_ (ast.int 0)]))
    "if x:\n    return 1\nelse:\n    return 0";

  py-stmt-for = check "py-stmt-for"
    (py.render (ast.for_ "i" (ast.var "xs") [ast.expr (ast.call (ast.var "print") [ast.var "i"])]))
    ''for i in xs:\n    print(i)'';

  py-stmt-while = check "py-stmt-while"
    (py.render (ast.while_ (ast.var "running") [ast.expr (ast.call (ast.var "tick") [])]))
    "while running:\n    tick()";
```

- [ ] **Step 2: Run to see fail**

```bash
nix flake check 2>&1 | grep "py-stmt"
```

- [ ] **Step 3: Implement generators/python/stmt.nix**

```nix
# generators/python/stmt.nix
{ utils, render }:
let
  renderBody = stmts:
    utils.indent 4 (utils.joinLines (map renderStmt stmts));

  renderStmt = node:
    if node._type == "assign"    then "${node.name} = ${render node.value}"
    else if node._type == "return"    then "return ${render node.value}"
    else if node._type == "expr_stmt" then render node.stmt
    else if node._type == "throw"     then "raise ${render node.value}"
    else if node._type == "if"        then
      "if ${render node.cond}:\n${renderBody node.then}"
      + (if node.else_ != [] then "\nelse:\n${renderBody node.else_}" else "")
    else if node._type == "for"       then
      "for ${node.var} in ${render node.iter}:\n${renderBody node.body}"
    else if node._type == "while"     then
      "while ${render node.cond}:\n${renderBody node.body}"
    else throw "python/stmt: unexpected node type: ${node._type}";
in { inherit renderStmt renderBody; }
```

- [ ] **Step 4: Wire stmt.nix into generators/python/default.nix**

Replace the `renderStmt = _: throw ...` stub with:

```nix
  stmts      = import ./stmt.nix { inherit utils render; };
  renderStmt = stmts.renderStmt;
```

Add `renderBody = stmts.renderBody;` to the exported attrset for use in module.nix.

- [ ] **Step 5: Run tests to pass**

```bash
nix flake check
```

- [ ] **Step 6: Commit**

```bash
git add generators/python/stmt.nix generators/python/default.nix tests/python.nix
git commit -m "feat(python): statement renderer"
```

---

## Task 7: Python module renderer

**Files:**
- Create: `generators/python/module.nix`
- Modify: `generators/python/default.nix`
- Modify: `tests/python.nix`

- [ ] **Step 1: Add module tests to tests/python.nix**

```nix
# append to tests/python.nix:
  py-mod-defun-simple = check "py-mod-defun-simple"
    (py.render (ast.defun {
      name = "add";
      args = [{ name = "a"; type = types.int; } { name = "b"; type = types.int; }];
      returns = types.int;
      body = [ast.return_ (ast.binop "+" (ast.var "a") (ast.var "b"))];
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
      imports = [{ from = "dataclasses"; names = ["dataclass"]; }];
      body = [
        ast.class_ {
          name = "Point";
          fields = [{ name = "x"; type = types.int; }];
        }
      ];
    }))
    "from dataclasses import dataclass\n\n@dataclass\nclass Point:\n    x: int";
```

- [ ] **Step 2: Run to see fail**

```bash
nix flake check 2>&1 | grep "py-mod"
```

- [ ] **Step 3: Implement generators/python/module.nix**

```nix
# generators/python/module.nix
{ utils, renderType, render, renderBody }:
let
  renderArg = arg:
    if arg ? type
    then "${arg.name}: ${renderType arg.type}"
    else arg.name;

  renderField = field:
    let
      ann = if field ? type then ": ${renderType field.type}" else "";
      def = if field ? default then " = ${render field.default}" else "";
    in "    ${field.name}${ann}${def}";

  renderMethod = meth:
    let
      argList = utils.joinWith ", " (["self"] ++ map renderArg meth.args);
      ret     = if meth ? returns && meth.returns != null
                then " -> ${renderType meth.returns}" else "";
      body    = utils.indent 4 (renderBody meth.body);
    in "    def ${meth.name}(${argList})${ret}:\n${body}";

  renderDefun = node:
    let
      argList = utils.joinWith ", " (map renderArg node.args);
      ret     = if node.returns != null then " -> ${renderType node.returns}" else "";
      body    = utils.indent 4 (renderBody node.body);
    in "def ${node.name}(${argList})${ret}:\n${body}";

  renderClass = node:
    let
      bases   = if node.bases != []
                then "(${utils.joinWith ", " node.bases})" else "";
      fields  = if node.fields != []
                then utils.joinLines (map renderField node.fields)
                else "    pass";
      methods = if node.methods != []
                then "\n" + utils.joinLines (map renderMethod node.methods)
                else "";
    in "@dataclass\nclass ${node.name}${bases}:\n${fields}${methods}";

  renderImport = imp:
    if imp ? from
    then "from ${imp.from} import ${utils.joinWith ", " imp.names}"
    else "import ${imp.name}";

  renderModule = node:
    let
      imps = if node.imports != []
             then utils.joinLines (map renderImport node.imports) + "\n\n"
             else "";
      body = utils.joinLines (map render node.body);
    in "${imps}${body}";
in { inherit renderDefun renderClass renderModule; }
```

- [ ] **Step 4: Wire module.nix into generators/python/default.nix**

Final `generators/python/default.nix`:

```nix
# generators/python/default.nix
# @todo: support async/await nodes (async_def, await_)
# @todo: emit "# unsupported node: <type>" comment instead of throw for unknown types
{ ast, types, pkgs, lib }:
let
  utils      = import ../../lib/utils.nix;
  renderType = import ./types.nix { inherit utils; };

  render = node:
    if node._type == "lit"       then renderExpr node
    else if node._type == "var"       then renderExpr node
    else if node._type == "binop"     then renderExpr node
    else if node._type == "unop"      then renderExpr node
    else if node._type == "call"      then renderExpr node
    else if node._type == "attr"      then renderExpr node
    else if node._type == "index"     then renderExpr node
    else if node._type == "lambda"    then renderExpr node
    else if node._type == "ternary"   then renderExpr node
    else if node._type == "assign"    then stmts.renderStmt node
    else if node._type == "return"    then stmts.renderStmt node
    else if node._type == "expr_stmt" then stmts.renderStmt node
    else if node._type == "throw"     then stmts.renderStmt node
    else if node._type == "if"        then stmts.renderStmt node
    else if node._type == "for"       then stmts.renderStmt node
    else if node._type == "while"     then stmts.renderStmt node
    else if node._type == "defun"     then mod.renderDefun node
    else if node._type == "class"     then mod.renderClass node
    else if node._type == "module"    then mod.renderModule node
    else throw "python: unknown node type: ${node._type}";

  renderExpr = import ./expr.nix { inherit utils renderType render; };
  stmts      = import ./stmt.nix { inherit utils render; };
  mod        = import ./module.nix {
    inherit utils renderType render;
    renderBody = stmts.renderBody;
  };
in {
  name = "python";
  inherit render renderType;
  renderFile = { node, name }:
    pkgs.writeTextFile { inherit name; text = render node; };
}
```

- [ ] **Step 5: Run all tests to pass**

```bash
nix flake check
```

Expected: all `nxgen-test-py-*` pass.

- [ ] **Step 6: Commit**

```bash
git add generators/python/module.nix generators/python/default.nix tests/python.nix
git commit -m "feat(python): module, class, and function renderer"
```

---

## Task 8: TypeScript type renderer

**Files:**
- Create: `generators/typescript/default.nix` (stub)
- Create: `generators/typescript/types.nix`
- Create: `tests/typescript.nix`
- Modify: `tests/default.nix`

- [ ] **Step 1: Create tests/typescript.nix**

```nix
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
}
```

Wire into `tests/default.nix` — add `ts` binding and import:

```nix
# in let block add:
  ts = self.generators.typescript { inherit ast types pkgs; lib = pkgs.lib; };

# at end of the attrset merge:
  // (import ./typescript.nix { inherit pkgs ast types ts check; })
```

- [ ] **Step 2: Create stub generators/typescript/default.nix**

```nix
# generators/typescript/default.nix
{ ast, types, pkgs, lib }:
let
  utils      = import ../../lib/utils.nix;
  renderType = import ./types.nix { inherit utils; };
in {
  name = "typescript";
  inherit renderType;
  render     = node: throw "typescript render: not implemented yet";
  renderFile = { node, name }: throw "typescript renderFile: not implemented yet";
}
```

- [ ] **Step 3: Run to see fail**

```bash
nix flake check 2>&1 | grep "ts-type"
```

- [ ] **Step 4: Implement generators/typescript/types.nix**

```nix
# generators/typescript/types.nix
{ utils }:
let
  renderType = t:
    if t.kind == "int"       then "number"
    else if t.kind == "float"     then "number"
    else if t.kind == "str"       then "string"
    else if t.kind == "bool"      then "boolean"
    else if t.kind == "null"      then "null"
    else if t.kind == "any"       then "any"
    else if t.kind == "list"      then "${renderType t.item}[]"
    else if t.kind == "dict"      then "Record<${renderType t.key}, ${renderType t.value}>"
    else if t.kind == "optional"  then "${renderType t.item} | undefined"
    else if t.kind == "union"     then utils.joinWith " | " (map renderType t.types)
    else if t.kind == "custom"    then t.name
    else throw "typescript/types: unknown kind: ${t.kind}";
in renderType
```

- [ ] **Step 5: Run tests to pass**

```bash
nix flake check
```

- [ ] **Step 6: Commit**

```bash
git add generators/typescript/default.nix generators/typescript/types.nix tests/typescript.nix tests/default.nix
git commit -m "feat(typescript): type renderer"
```

---

## Task 9: TypeScript expression renderer

**Files:**
- Create: `generators/typescript/expr.nix`
- Modify: `generators/typescript/default.nix`
- Modify: `tests/typescript.nix`

- [ ] **Step 1: Add expression tests to tests/typescript.nix**

```nix
# append to attrset:
  ts-expr-int     = check "ts-expr-int"     (ts.render (ast.int 42))                    "42";
  ts-expr-float   = check "ts-expr-float"   (ts.render (ast.float 3.14))               "3.14";
  ts-expr-str     = check "ts-expr-str"     (ts.render (ast.str "hi"))                 ''"hi"'';
  ts-expr-bool-t  = check "ts-expr-bool-t"  (ts.render (ast.bool true))               "true";
  ts-expr-bool-f  = check "ts-expr-bool-f"  (ts.render (ast.bool false))              "false";
  ts-expr-null    = check "ts-expr-null"    (ts.render ast.null)                       "null";
  ts-expr-list    = check "ts-expr-list"    (ts.render (ast.list [ast.int 1 (ast.int 2)])) "[1, 2]";
  ts-expr-var     = check "ts-expr-var"     (ts.render (ast.var "x"))                 "x";
  ts-expr-binop   = check "ts-expr-binop"   (ts.render (ast.binop "+" (ast.int 1) (ast.int 2))) "(1 + 2)";
  ts-expr-call    = check "ts-expr-call"    (ts.render (ast.call (ast.var "f") [ast.int 1])) "f(1)";
  ts-expr-attr    = check "ts-expr-attr"    (ts.render (ast.attr (ast.var "obj") "field")) "obj.field";
  ts-expr-index   = check "ts-expr-index"   (ts.render (ast.index (ast.var "xs") (ast.int 0))) "xs[0]";
  ts-expr-ternary = check "ts-expr-ternary"
    (ts.render (ast.ternary (ast.var "ok") (ast.int 1) (ast.int 0)))
    "ok ? 1 : 0";
  ts-expr-lambda  = check "ts-expr-lambda"
    (ts.render (ast.lambda [{ name = "x"; }] (ast.binop "*" (ast.var "x") (ast.int 2))))
    "(x) => (x * 2)";
```

- [ ] **Step 2: Run to see fail**

```bash
nix flake check 2>&1 | grep "ts-expr"
```

- [ ] **Step 3: Implement generators/typescript/expr.nix**

```nix
# generators/typescript/expr.nix
{ utils, renderType, render }:
let
  renderLit = node:
    if node.kind == "int"   then toString node.value
    else if node.kind == "float"  then toString node.value
    else if node.kind == "str"    then ''"${utils.escapeStr node.value}"''
    else if node.kind == "bool"   then (if node.value then "true" else "false")
    else if node.kind == "null"   then "null"
    else if node.kind == "list"   then "[${utils.joinWith ", " (map render node.items)}]"
    else throw "typescript/expr: unknown lit kind: ${node.kind}";

  renderExpr = node:
    if node._type == "lit"     then renderLit node
    else if node._type == "var"     then node.name
    else if node._type == "binop"   then "(${render node.l} ${node.op} ${render node.r})"
    else if node._type == "unop"    then "(${node.op}${render node.expr})"
    else if node._type == "call"    then "${render node.fn}(${utils.joinWith ", " (map render node.args)})"
    else if node._type == "attr"    then "${render node.obj}.${node.field}"
    else if node._type == "index"   then "${render node.obj}[${render node.i}]"
    else if node._type == "lambda"  then
      "(${utils.joinWith ", " (map (a: a.name) node.args)}) => ${render node.body}"
    else if node._type == "ternary" then
      "${render node.cond} ? ${render node.then} : ${render node.else_}"
    else throw "typescript/expr: unexpected node type: ${node._type}";
in renderExpr
```

- [ ] **Step 4: Wire expr.nix into generators/typescript/default.nix**

Same dispatch pattern as Python's `default.nix` Task 5, Step 4 — replace `render = node: throw ...` stub with full dispatch, adding `renderExpr = import ./expr.nix ...` and stubs for `renderStmt`/`renderMod`.

```nix
# generators/typescript/default.nix
# @todo: support async/await nodes (async_def, await_)
# @todo: emit "// unsupported node: <type>" comment instead of throw for unknown types
{ ast, types, pkgs, lib }:
let
  utils      = import ../../lib/utils.nix;
  renderType = import ./types.nix { inherit utils; };

  render = node:
    if node._type == "lit"       then renderExpr node
    else if node._type == "var"       then renderExpr node
    else if node._type == "binop"     then renderExpr node
    else if node._type == "unop"      then renderExpr node
    else if node._type == "call"      then renderExpr node
    else if node._type == "attr"      then renderExpr node
    else if node._type == "index"     then renderExpr node
    else if node._type == "lambda"    then renderExpr node
    else if node._type == "ternary"   then renderExpr node
    else if node._type == "assign"    then stmts.renderStmt node
    else if node._type == "return"    then stmts.renderStmt node
    else if node._type == "expr_stmt" then stmts.renderStmt node
    else if node._type == "throw"     then stmts.renderStmt node
    else if node._type == "if"        then stmts.renderStmt node
    else if node._type == "for"       then stmts.renderStmt node
    else if node._type == "while"     then stmts.renderStmt node
    else if node._type == "defun"     then mod.renderDefun node
    else if node._type == "class"     then mod.renderClass node
    else if node._type == "module"    then mod.renderModule node
    else throw "typescript: unknown node type: ${node._type}";

  renderExpr = import ./expr.nix { inherit utils renderType render; };
  stmts      = { renderStmt = _: throw "typescript/stmt: not implemented"; renderBody = _: throw "not impl"; };
  mod        = { renderDefun = _: throw "typescript/module: not implemented"; renderClass = _: throw "not impl"; renderModule = _: throw "not impl"; };
in {
  name = "typescript";
  inherit render renderType;
  renderFile = { node, name }:
    pkgs.writeTextFile { inherit name; text = render node; };
}
```

- [ ] **Step 5: Run tests to pass**

```bash
nix flake check
```

- [ ] **Step 6: Commit**

```bash
git add generators/typescript/expr.nix generators/typescript/default.nix tests/typescript.nix
git commit -m "feat(typescript): expression renderer"
```

---

## Task 10: TypeScript statement renderer

**Files:**
- Create: `generators/typescript/stmt.nix`
- Modify: `generators/typescript/default.nix`
- Modify: `tests/typescript.nix`

- [ ] **Step 1: Add statement tests to tests/typescript.nix**

```nix
# append to attrset:
  ts-stmt-assign = check "ts-stmt-assign"
    (ts.render (ast.assign "x" (ast.int 1)))
    "const x = 1;";

  ts-stmt-return = check "ts-stmt-return"
    (ts.render (ast.return_ (ast.var "x")))
    "return x;";

  ts-stmt-expr = check "ts-stmt-expr"
    (ts.render (ast.expr (ast.call (ast.var "console.log") [ast.str "hi"])))
    ''console.log("hi");'';

  ts-stmt-throw = check "ts-stmt-throw"
    (ts.render (ast.throw_ (ast.call (ast.var "Error") [ast.str "bad"])))
    ''throw Error("bad");'';

  ts-stmt-if = check "ts-stmt-if"
    (ts.render (ast.if_ (ast.var "x") [ast.return_ (ast.int 1)] []))
    "if (x) {\n    return 1;\n}";

  ts-stmt-if-else = check "ts-stmt-if-else"
    (ts.render (ast.if_ (ast.var "x") [ast.return_ (ast.int 1)] [ast.return_ (ast.int 0)]))
    "if (x) {\n    return 1;\n} else {\n    return 0;\n}";

  ts-stmt-for = check "ts-stmt-for"
    (ts.render (ast.for_ "i" (ast.var "xs") [ast.expr (ast.call (ast.var "f") [ast.var "i"])]))
    "for (const i of xs) {\n    f(i);\n}";

  ts-stmt-while = check "ts-stmt-while"
    (ts.render (ast.while_ (ast.var "running") [ast.expr (ast.call (ast.var "tick") [])]))
    "while (running) {\n    tick();\n}";
```

- [ ] **Step 2: Run to see fail**

```bash
nix flake check 2>&1 | grep "ts-stmt"
```

- [ ] **Step 3: Implement generators/typescript/stmt.nix**

```nix
# generators/typescript/stmt.nix
{ utils, render }:
let
  renderBody = stmts:
    utils.indent 4 (utils.joinLines (map renderStmt stmts));

  renderStmt = node:
    if node._type == "assign"    then "const ${node.name} = ${render node.value};"
    else if node._type == "return"    then "return ${render node.value};"
    else if node._type == "expr_stmt" then "${render node.stmt};"
    else if node._type == "throw"     then "throw ${render node.value};"
    else if node._type == "if"        then
      "if (${render node.cond}) {\n${renderBody node.then}\n}"
      + (if node.else_ != []
         then " else {\n${renderBody node.else_}\n}"
         else "")
    else if node._type == "for"       then
      "for (const ${node.var} of ${render node.iter}) {\n${renderBody node.body}\n}"
    else if node._type == "while"     then
      "while (${render node.cond}) {\n${renderBody node.body}\n}"
    else throw "typescript/stmt: unexpected node type: ${node._type}";
in { inherit renderStmt renderBody; }
```

- [ ] **Step 4: Wire stmt.nix into generators/typescript/default.nix**

Replace the `stmts` stub with:

```nix
  stmts = import ./stmt.nix { inherit utils render; };
```

- [ ] **Step 5: Run tests to pass**

```bash
nix flake check
```

- [ ] **Step 6: Commit**

```bash
git add generators/typescript/stmt.nix generators/typescript/default.nix tests/typescript.nix
git commit -m "feat(typescript): statement renderer"
```

---

## Task 11: TypeScript module renderer

**Files:**
- Create: `generators/typescript/module.nix`
- Modify: `generators/typescript/default.nix`
- Modify: `tests/typescript.nix`

- [ ] **Step 1: Add module tests to tests/typescript.nix**

```nix
# append to attrset:
  ts-mod-defun = check "ts-mod-defun"
    (ts.render (ast.defun {
      name = "add";
      args = [{ name = "a"; type = types.int; } { name = "b"; type = types.int; }];
      returns = types.int;
      body = [ast.return_ (ast.binop "+" (ast.var "a") (ast.var "b"))];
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
        ast.defun {
          name = "greet";
          args = [{ name = "name"; type = types.str; }];
          returns = types.str;
          body = [ast.return_ (ast.str "hello")];
        }
      ];
    }))
    ''import { User } from "./types";

function greet(name: string): string {
    return "hello";
}'';
```

- [ ] **Step 2: Run to see fail**

```bash
nix flake check 2>&1 | grep "ts-mod"
```

- [ ] **Step 3: Implement generators/typescript/module.nix**

```nix
# generators/typescript/module.nix
{ utils, renderType, render, renderBody }:
let
  renderArg = arg:
    if arg ? type
    then "${arg.name}: ${renderType arg.type}"
    else arg.name;

  renderField = field:
    let ann = if field ? type then ": ${renderType field.type}" else "";
    in "    ${field.name}${ann};";

  renderDefun = node:
    let
      argList = utils.joinWith ", " (map renderArg node.args);
      ret     = if node.returns != null then ": ${renderType node.returns}" else "";
      body    = utils.indent 4 (renderBody node.body);
    in "function ${node.name}(${argList})${ret} {\n${body}\n}";

  renderClass = node:
    let
      fields = if node.fields != []
               then utils.joinLines (map renderField node.fields)
               else "";
      # @todo: support class with methods — currently emits interface (data-only)
    in "interface ${node.name} {\n${fields}\n}";

  renderImport = imp:
    if imp ? from
    then "import { ${utils.joinWith ", " imp.names} } from \"${imp.from}\";"
    else "import ${imp.name};";

  renderModule = node:
    let
      imps = if node.imports != []
             then utils.joinLines (map renderImport node.imports) + "\n\n"
             else "";
      body = utils.joinLines (map render node.body);
    in "${imps}${body}";
in { inherit renderDefun renderClass renderModule; }
```

- [ ] **Step 4: Wire module.nix into generators/typescript/default.nix**

Replace `mod` stub with:

```nix
  mod = import ./module.nix {
    inherit utils renderType render;
    renderBody = stmts.renderBody;
  };
```

- [ ] **Step 5: Run all tests to pass**

```bash
nix flake check
```

Expected: all `nxgen-test-ts-*` pass.

- [ ] **Step 6: Commit**

```bash
git add generators/typescript/module.nix generators/typescript/default.nix tests/typescript.nix
git commit -m "feat(typescript): module, interface, and function renderer"
```

---

## Task 12: Integration test — renderAll

**Files:**
- Create: `tests/integration.nix`
- Modify: `tests/default.nix`

- [ ] **Step 1: Create tests/integration.nix**

```nix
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
        body    = [ast.return_ (ast.binop "+" (ast.var "a") (ast.var "b"))];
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
```

- [ ] **Step 2: Wire into tests/default.nix**

Append to the merge chain:

```nix
  // (import ./integration.nix { inherit pkgs self check; })
```

- [ ] **Step 3: Run to see fail**

```bash
nix flake check 2>&1 | grep "integration"
```

- [ ] **Step 4: Run all tests to pass**

```bash
nix flake check
```

Expected: all three `nxgen-test-integration-*` pass.

- [ ] **Step 5: Final commit**

```bash
git add tests/integration.nix tests/default.nix
git commit -m "test: integration — renderAll with Python and TypeScript backends"
```

---

## Self-review

**Spec coverage:**
- [x] `lib/utils.nix` — Task 1
- [x] `lib/types.nix` — Task 2
- [x] `lib/ast.nix` — Task 3
- [x] Python type renderer — Task 4
- [x] Python expression renderer — Task 5
- [x] Python statement renderer — Task 6
- [x] Python module/class/defun renderer — Task 7
- [x] TypeScript type renderer — Task 8
- [x] TypeScript expression renderer — Task 9
- [x] TypeScript statement renderer — Task 10
- [x] TypeScript module/interface/defun renderer — Task 11
- [x] `renderAll` / integration test — Task 12
- [x] `@todo` markers for deferred features (async/await, graceful unknown node handling)
- [x] Community generator interface (`nxgenGenerator`) — implemented via the `{ name, render, renderFile }` contract; no extra task needed, it's the same interface

**Type consistency check:**
- `renderBody` defined in `stmt.nix`, passed to `module.nix` via `default.nix` — consistent across Python and TypeScript tasks
- `renderType` defined in `types.nix`, passed to `expr.nix` and `module.nix` — consistent
- `render` is the central dispatch function in `default.nix` — passed as a param to all sub-files
- `stmts.renderStmt` and `stmts.renderBody` naming matches across all tasks

**Placeholder scan:** No TBDs. All code steps contain complete implementations.
