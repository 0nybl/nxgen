# generators/typescript/expr.nix
{ utils, renderType, render }:
let
  floatToStr = v:
    let s = builtins.toJSON v;
    in builtins.replaceStrings [ "\"" ] [ "" ] s;

  renderLit = node:
    if node.kind == "int"   then toString node.value
    else if node.kind == "float"  then floatToStr node.value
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
      "${render node.cond} ? ${render node.then_} : ${render node.else_}"
    else throw "typescript/expr: unexpected node type: ${node._type}";
in renderExpr
