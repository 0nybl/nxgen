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
      body    = renderBody node.body;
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
    then ''import { ${utils.joinWith ", " imp.names} } from "${imp.from}";''
    else "import ${imp.name};";

  renderModule = node:
    let
      imps = if node.imports != []
             then utils.joinLines (map renderImport node.imports) + "\n\n"
             else "";
      body = utils.joinLines (map render node.body);
    in "${imps}${body}";
in { inherit renderDefun renderClass renderModule; }
