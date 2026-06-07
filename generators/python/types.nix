# generators/python/types.nix
{ utils }:
let
  renderType = t:
    if t.kind == "int"       then "int"
    else if t.kind == "float"     then "float"
    else if t.kind == "str"       then "str"
    else if t.kind == "bool"      then "bool"
    else if t.kind == "null"      then "None"
    else if t.kind == "any"       then "Any"
    else if t.kind == "list"      then "list[${renderType t.item}]"
    else if t.kind == "dict"      then "dict[${renderType t.key}, ${renderType t.value}]"
    else if t.kind == "optional"  then "Optional[${renderType t.item}]"
    else if t.kind == "union"     then utils.joinWith " | " (map renderType t.types)
    else if t.kind == "custom"    then t.name
    else throw "python/types: unknown kind: ${t.kind}";
in renderType
