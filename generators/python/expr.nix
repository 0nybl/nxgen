# generators/python/expr.nix
{ utils, renderType, render }:
let
  floatToStr = f: builtins.replaceStrings [ "\"" ] [ "" ] (builtins.toJSON f);

  renderLit = node:
    if node.kind == "int"   then toString node.value
    else if node.kind == "float"  then floatToStr node.value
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
      "${render node.then_} if ${render node.cond} else ${render node.else_}"
    else throw "python/expr: unexpected node type: ${node._type}";
in renderExpr
