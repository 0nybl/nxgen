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
