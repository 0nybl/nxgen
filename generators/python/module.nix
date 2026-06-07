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
      body    = renderBody meth.body;
    in "    def ${meth.name}(${argList})${ret}:\n${body}";

  renderDefun = node:
    let
      argList = utils.joinWith ", " (map renderArg node.args);
      ret     = if node.returns != null then " -> ${renderType node.returns}" else "";
      body    = renderBody node.body;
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

  hasClasses = nodes:
    builtins.any (n: n._type == "class") nodes;

  renderModule = node:
    let
      userImps   = map renderImport node.imports;
      autoImps   = if hasClasses node.body
                   then [ "from dataclasses import dataclass" ]
                   else [];
      allImps    = autoImps ++ userImps;
      imps       = if allImps != []
                   then utils.joinLines allImps + "\n\n"
                   else "";
      body       = utils.joinLines (map render node.body);
    in "${imps}${body}";
in { inherit renderDefun renderClass renderModule; }
