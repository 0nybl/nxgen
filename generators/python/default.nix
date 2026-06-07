# generators/python/default.nix
{ ast, types, pkgs, lib }:
let
  utils      = import ../../lib/utils.nix;
  renderType = import ./types.nix { inherit utils; };
in {
  name = "python";
  inherit renderType;
  render     = node: throw "python render: not implemented yet";
  renderFile = { node, name }: throw "python renderFile: not implemented yet";
}
