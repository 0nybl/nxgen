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
    else if node._type == "let"        then stmts.renderStmt node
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
  stmts      = import ./stmt.nix { inherit utils render; };
  mod        = import ./module.nix {
    inherit utils renderType render;
    renderBody = stmts.renderBody;
  };
in {
  name = "typescript";
  inherit render renderType;
  renderFile = { node, name }:
    pkgs.writeTextFile { inherit name; text = render node; };
}
