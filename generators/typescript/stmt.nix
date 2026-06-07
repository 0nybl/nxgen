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
      "if (${render node.cond}) {\n${renderBody node.then_}\n}"
      + (if node.else_ != []
         then " else {\n${renderBody node.else_}\n}"
         else "")
    else if node._type == "for"       then
      "for (const ${node.var} of ${render node.iter}) {\n${renderBody node.body}\n}"
    else if node._type == "while"     then
      "while (${render node.cond}) {\n${renderBody node.body}\n}"
    else throw "typescript/stmt: unexpected node type: ${node._type}";
in { inherit renderStmt renderBody; }
