{
  int    = { _type = "type"; kind = "int"; };
  float  = { _type = "type"; kind = "float"; };
  str    = { _type = "type"; kind = "str"; };
  bool   = { _type = "type"; kind = "bool"; };
  null   = { _type = "type"; kind = "null"; };
  any    = { _type = "type"; kind = "any"; };

  list     = t:     { _type = "type"; kind = "list";     item = t; };
  dict     = k: v:  { _type = "type"; kind = "dict";     key = k; value = v; };
  optional = t:     { _type = "type"; kind = "optional"; item = t; };
  union    = ts:    { _type = "type"; kind = "union";    types = ts; };
  custom   = name:  { _type = "type"; kind = "custom";   inherit name; };
}
