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
