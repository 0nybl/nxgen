# generators/python/stmt.nix
{ utils, render }:
let
  stripParens = s:
    let len = builtins.stringLength s;
    in if len >= 2
          && builtins.substring 0 1 s == "("
          && builtins.substring (len - 1) 1 s == ")"
       then builtins.substring 1 (len - 2) s
       else s;

  renderBody = stmts:
    utils.indent 4 (utils.joinLines (map renderStmt stmts));

  renderStmt = node:
    if node._type == "let"        then "${node.name} = ${render node.value}"
    else if node._type == "assign"    then "${node.name} = ${render node.value}"
    else if node._type == "return"    then "return ${render node.value}"
    else if node._type == "expr_stmt" then render node.stmt
    else if node._type == "throw"     then "raise ${render node.value}"
    else if node._type == "if"        then
      "if ${stripParens (render node.cond)}:\n${renderBody node.then_}"
      + (if node.else_ != [] then "\nelse:\n${renderBody node.else_}" else "")
    else if node._type == "for"       then
      "for ${node.var} in ${render node.iter}:\n${renderBody node.body}"
    else if node._type == "while"     then
      "while ${stripParens (render node.cond)}:\n${renderBody node.body}"
    else throw "python/stmt: unexpected node type: ${node._type}";
in { inherit renderStmt renderBody; }
