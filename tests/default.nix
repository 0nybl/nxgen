{ pkgs, self }:
let
  utils = import ../lib/utils.nix;
  types = import ../lib/types.nix;

  check = name: got: expected:
    let ok = got == expected;
    in pkgs.runCommand "nxgen-test-${name}" {} (
      if ok then "touch $out"
      else ''
        echo "FAIL: ${name}"
        echo "Expected: ${pkgs.lib.escapeShellArg expected}"
        echo "Got:      ${pkgs.lib.escapeShellArg got}"
        exit 1
      ''
    );
in {
  utils-indent = check "utils-indent"
    (utils.indent 4 "hello\nworld")
    "    hello\n    world";

  utils-joinLines = check "utils-joinLines"
    (utils.joinLines ["a" "b" "c"])
    "a\nb\nc";

  utils-joinWith = check "utils-joinWith"
    (utils.joinWith ", " ["x" "y" "z"])
    "x, y, z";

  utils-escapeStr-quote  = check "utils-escapeStr-quote"
    (utils.escapeStr ''say "hi"'')
    ''say \"hi\"'';

  utils-escapeStr-newline = check "utils-escapeStr-newline"
    (utils.escapeStr "line1\nline2")
    ''line1\nline2'';

  utils-escapeStr-tab = check "utils-escapeStr-tab"
    (utils.escapeStr "a\tb")
    ''a\tb'';

  utils-escapeStr-backslash = check "utils-escapeStr-backslash"
    (utils.escapeStr ''a\b'')
    ''a\\b'';

  types-int-kind = check "types-int-kind"
    types.int.kind "int";

  types-list-kind = check "types-list-kind"
    (types.list types.str).kind "list";

  types-optional-item-kind = check "types-optional-item-kind"
    (types.optional types.bool).item.kind "bool";

  types-union-length = check "types-union-length"
    (toString (builtins.length (types.union [types.int types.str]).types))
    "2";
}
