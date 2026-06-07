# tests/typescript.nix
{ pkgs, ast, types, ts, check }:
{
  ts-type-int      = check "ts-type-int"      (ts.renderType types.int)       "number";
  ts-type-float    = check "ts-type-float"    (ts.renderType types.float)     "number";
  ts-type-str      = check "ts-type-str"      (ts.renderType types.str)       "string";
  ts-type-bool     = check "ts-type-bool"     (ts.renderType types.bool)      "boolean";
  ts-type-null     = check "ts-type-null"     (ts.renderType types.null)      "null";
  ts-type-any      = check "ts-type-any"      (ts.renderType types.any)       "any";
  ts-type-list     = check "ts-type-list"     (ts.renderType (types.list types.int)) "number[]";
  ts-type-dict     = check "ts-type-dict"     (ts.renderType (types.dict types.str types.int)) "Record<string, number>";
  ts-type-optional = check "ts-type-optional" (ts.renderType (types.optional types.str)) "string | undefined";
  ts-type-union    = check "ts-type-union"    (ts.renderType (types.union [types.int types.str])) "number | string";
  ts-type-custom   = check "ts-type-custom"   (ts.renderType (types.custom "User")) "User";
}
