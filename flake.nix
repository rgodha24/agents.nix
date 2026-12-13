{
  description = "Coding agents (agy, claude-code, codex, herdr, opencode, pi, t3code) tracking each upstream's fastest release channel";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = {
    self,
    nixpkgs,
  }: let
    inherit (nixpkgs) lib;
    systems = ["x86_64-linux" "aarch64-linux" "aarch64-darwin"];
    sources = lib.importJSON ./sources.json;

    # Every package is a prebuilt upstream release, so there is nothing to compile.
    mkAgents = pkgs: let
      system = pkgs.stdenv.hostPlatform.system;
      args = name: let
        source = sources.${name};
        asset = source.systems.${system} or (throw "${name} has no release asset for ${system}");
      in {
        inherit (source) version;
        src = pkgs.fetchurl {inherit (asset) url hash;};
      };
    in
      lib.genAttrs ["agy" "claude-code" "codex" "herdr" "opencode" "pi" "t3code"] (
        name: pkgs.callPackage ./pkgs/${name}.nix (args name)
      );
  in {
    packages = lib.genAttrs systems (system: let
      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfree = true;
      };
      agents = mkAgents pkgs;
    in
      agents
      // {
        default = pkgs.symlinkJoin {
          name = "agents";
          paths = lib.attrValues agents;
        };
      });

    overlays.default = final: _prev: mkAgents final;

    formatter = lib.genAttrs systems (system: nixpkgs.legacyPackages.${system}.alejandra);
  };
}
