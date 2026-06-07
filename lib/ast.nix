{
  # Literals
  int   = v: { _type = "lit"; kind = "int";   value = v; };
  float = v: { _type = "lit"; kind = "float"; value = v; };
  str   = v: { _type = "lit"; kind = "str";   value = v; };
  bool  = v: { _type = "lit"; kind = "bool";  value = v; };
  null  =    { _type = "lit"; kind = "null"; };
  list  = items: { _type = "lit"; kind = "list"; inherit items; };

  # Expressions
  var     = name:               { _type = "var";     inherit name; };
  binop   = op: l: r:          { _type = "binop";   inherit op l r; };
  unop    = op: expr:          { _type = "unop";    inherit op expr; };
  call    = fn: args:          { _type = "call";    inherit fn args; };
  attr    = obj: field:        { _type = "attr";    inherit obj field; };
  index   = obj: i:            { _type = "index";   inherit obj i; };
  lambda  = args: body:        { _type = "lambda";  inherit args body; };
  ternary = cond: then_: else_: { _type = "ternary"; cond = cond; then_ = then_; else_ = else_; };

  # Statements
  let_    = name: value:           { _type = "let";       inherit name value; };
  assign  = name: value:           { _type = "assign";    inherit name value; };
  return_ = value:                 { _type = "return";    inherit value; };
  if_     = cond: then_: else_:     { _type = "if";        cond = cond; then_ = then_; else_ = else_; };
  for_    = var: iter: body:       { _type = "for";       inherit var iter body; };
  while_  = cond: body:            { _type = "while";     inherit cond body; };
  expr    = stmt:                  { _type = "expr_stmt"; inherit stmt; };
  throw_  = value:                 { _type = "throw";     inherit value; };

  # Definitions
  defun = { name, args, returns ? null, body }:
    { _type = "defun"; inherit name args returns body; };

  class_ = { name, bases ? [], fields ? [], methods ? [] }:
    { _type = "class"; inherit name bases fields methods; };

  module = { imports ? [], body }:
    { _type = "module"; inherit imports body; };
}
