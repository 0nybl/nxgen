let
  indent = n: text:
    let spaces = builtins.concatStringsSep "" (builtins.genList (_: " ") n);
    in builtins.replaceStrings [ "\n" ] [ "\n${spaces}" ] "${spaces}${text}";

  joinLines = builtins.concatStringsSep "\n";

  joinWith = builtins.concatStringsSep;

  escapeStr = s:
    builtins.replaceStrings
      [ "\\" "\"" "\n" "\t" ]
      [ "\\\\" "\\\"" "\\n" "\\t" ]
      s;
in { inherit indent joinLines joinWith escapeStr; }
