# generators/typescript/default.nix
# @todo: support async/await nodes (async_def, await_)
# @todo: emit "// unsupported node: <type>" comment instead of throw for unknown types
{ ast, types, pkgs, lib }:
let
  utils      = import ../../lib/utils.nix;
  renderType = import ./types.nix { inherit utils; };
in {
  name = "typescript";
  inherit renderType;
  render     = node: throw "typescript render: not implemented yet";
  renderFile = { node, name }: throw "typescript renderFile: not implemented yet";
}
