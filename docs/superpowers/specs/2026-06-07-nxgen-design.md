# nxgen — Design Spec

## Overview

`nxgen` is a universal code generation framework where Nix serves as the intermediate representation (AST). A single Nix program description can be rendered into multiple target languages by passing it through different generator backends.

**Analogy:** Nix is the IR, generators are compiler backends. Write once, emit anywhere.

---

## Scope (v1)

**Target languages:** Python, TypeScript  
**Future:** Ruby, Go, Rust, Java — any language is a new backend file  
**Distribution:** Nix flake, pullable via `github:nxgen-org/nxgen` (org name TBD)

---

## Architecture

### Layers

```
lib/ast.nix       — AST node constructors (the "language")
lib/types.nix     — type system (int, str, list<T>, optional<T>, ...)
lib/utils.nix     — shared helpers (indent, join, escape, ...)
generators/python/     — Python backend
generators/typescript/ — TypeScript backend
tests/            — per-generator test suites
```

### Data Flow

```
User writes Nix AST
      ↓
lib/ast.nix constructors build attrset tree
      ↓
generator.render(ast) traverses tree, emits target language string
      ↓
pkgs.writeTextFile or stdout (via CLI)
```

### Key Principle: One AST, Many Backends

```nix
let
  program = ast.module { body = [ ... ]; };
in {
  python     = py.render program;
  typescript = ts.render program;
}
```

The AST is immutable and language-agnostic. Adding a new language = new backend directory only.

---

## AST Node Types (`lib/ast.nix`)

### Literals
| Constructor | Example | Description |
|-------------|---------|-------------|
| `ast.int v` | `ast.int 42` | integer literal |
| `ast.float v` | `ast.float 3.14` | float literal |
| `ast.str v` | `ast.str "hello"` | string literal |
| `ast.bool v` | `ast.bool true` | boolean literal |
| `ast.null` | `ast.null` | null/None/nil |
| `ast.list items` | `ast.list [ast.int 1 ast.int 2]` | list literal |

### Expressions
| Constructor | Description |
|-------------|-------------|
| `ast.var name` | variable reference |
| `ast.binop op l r` | binary operation (`+`, `-`, `==`, `&&`, etc.) |
| `ast.unop op expr` | unary operation (`!`, `-`, etc.) |
| `ast.call fn args` | function call |
| `ast.attr obj field` | attribute access (`obj.field`) |
| `ast.index obj i` | index access (`obj[i]`) |
| `ast.lambda args body` | anonymous function |
| `ast.ternary cond then else_` | conditional expression |

### Statements
| Constructor | Description |
|-------------|-------------|
| `ast.assign name value` | variable assignment |
| `ast.return_ value` | return statement |
| `ast.if_ cond then else_` | conditional |
| `ast.for_ var iter body` | for loop |
| `ast.while_ cond body` | while loop |
| `ast.expr stmt` | expression as statement |
| `ast.throw_ value` | raise/throw exception |

### Definitions
| Constructor | Description |
|-------------|-------------|
| `ast.defun { name, args, returns, body }` | function definition |
| `ast.class_ { name, bases, fields, methods }` | class definition |
| `ast.module { imports, body }` | top-level module |

### Type System (`lib/types.nix`)
```nix
types.int
types.float
types.str
types.bool
types.null
types.any
types.list t           # list<T>
types.dict k v         # dict<K, V>
types.optional t       # T | None / T | undefined
types.union [ t1 t2 ]  # T1 | T2
types.custom name      # user-defined named type
```

---

## Generator Interface

Every backend must implement:

```nix
# generators/<lang>/default.nix
{ ast, types, pkgs, lib }:
{
  # render AST node to string
  render = node: ...;

  # render to file derivation
  renderFile = { node, name }: pkgs.writeTextFile { inherit name; text = render node; };
}
```

Internally each backend splits into:
- `types.nix` — type system mapping (e.g. `types.int` → `"int"` in Python, `"number"` in TS)
- `expr.nix` — expression renderer
- `stmt.nix` — statement renderer
- `module.nix` — module/class/function renderer

---

## Usage Example

```nix
let
  nxgen = import ./flake.nix;
  ast   = nxgen.lib.ast;
  types = nxgen.lib.types;
  py    = nxgen.generators.python { inherit ast types; };
  ts    = nxgen.generators.typescript { inherit ast types; };

  program = ast.module {
    imports = [{ from = "dataclasses"; names = [ "dataclass" ]; }];
    body = [
      (ast.class_ {
        name = "User";
        fields = [
          { name = "id";    type = types.int; }
          { name = "email"; type = types.str; }
          { name = "active"; type = types.bool; default = ast.bool true; }
        ];
      })
      (ast.defun {
        name = "get_user";
        args = [{ name = "id"; type = types.int; }];
        returns = types.optional types.str;
        body = [
          (ast.return_ (ast.call (ast.var "db.find") [ (ast.var "id") ]))
        ];
      })
    ];
  };
in {
  python     = py.render program;
  typescript = ts.render program;
}
```

**Python output:**
```python
from dataclasses import dataclass

@dataclass
class User:
    id: int
    email: str
    active: bool = True

def get_user(id: int) -> Optional[str]:
    return db.find(id)
```

**TypeScript output:**
```typescript
interface User {
    id: number;
    email: string;
    active: boolean;
}

function get_user(id: number): string | undefined {
    return db.find(id);
}
```

---

## Flake API

```nix
outputs = { self, nixpkgs }: {
  lib = {
    ast    = import ./lib/ast.nix;
    types  = import ./lib/types.nix;

    # render one AST through multiple generators, returns attrset { <lang> = string; }
    renderAll = { generators, program }:
      builtins.listToAttrs (map (gen: {
        name  = gen.name;
        value = gen.render program;
      }) generators);
  };

  generators = {
    python     = import ./generators/python;
    typescript = import ./generators/typescript;
  };
};
```

---

## Extensibility

### Core extensibility
- **New language:** add `generators/<lang>/` implementing the generator interface
- **New AST nodes:** add to `lib/ast.nix`; existing backends ignore unknown nodes gracefully
- **Third-party backends:** any flake can implement the generator interface and be passed directly

### Community ecosystem

`nxgen` is designed as a **core + ecosystem** model. The core provides the AST and official backends; the community publishes independent generator flakes.

**Community generator convention:**

Any flake that exports `nxgenGenerator` is a valid nxgen backend:

```nix
# github:someone/nxgen-ruby / flake.nix
outputs = { self, nxgen }: {
  nxgenGenerator = {
    name = "ruby";
    render = node: ...;  # implements generator interface
  };
};
```

**User composes generators freely:**

```nix
inputs = {
  nxgen.url      = "github:nxgen-org/nxgen";
  nxgen-ruby.url = "github:someone/nxgen-ruby";
  nxgen-go.url   = "github:someone/nxgen-go";
};

outputs = { nxgen, nxgen-ruby, nxgen-go, ... }: {
  packages.x86_64-linux.code = nxgen.lib.renderAll {
    generators = [
      nxgen.generators.python
      nxgen.generators.typescript
      nxgen-ruby.nxgenGenerator
      nxgen-go.nxgenGenerator
    ];
    program = myAst;
  };
};
```

**Conventions for community generators:**
- Repo name: `nxgen-<language>` or `nxgen-<language>-<variant>` (e.g. `nxgen-ruby`, `nxgen-python-django`)
- Export: `nxgenGenerator` attrset with `name` and `render` fields
- Topic tag on GitHub: `nxgen-generator` — enables discovery

**Official generators** live under `github:nxgen-generators/<lang>` org.  
**Community generators** are independent flakes — nxgen core has no registry, discovery is via GitHub topic.

### AST extensions

Community can also extend the AST itself for language-specific constructs:

```nix
# nxgen-python-async adds async/await nodes
nxgen.lib.extendAst {
  async_def  = { name, args, returns, body }: { _type = "async_def"; ... };
  await_     = expr: { _type = "await"; inherit expr; };
}
```

Official backends ignore unknown node types by default (emit a comment `# unsupported node: <type>`), so AST extensions are backwards-compatible.

---

## Constraints & Limitations

- Nix has no true loops — iteration in generator logic uses recursion (`builtins.map`, `builtins.foldl'`)
- No runtime type inference — types must be declared explicitly in the AST
- No side effects — generators are pure functions; file writing happens in writers only
- v1 does not support: generics with constraints, macros, async/await (planned)

---

## Testing Strategy

Each generator has a test file (`tests/python.nix`, `tests/typescript.nix`) that:
1. Constructs an AST node
2. Calls `render`
3. Asserts the output string equals expected

Tests run via `nix eval` — no external test framework needed.
