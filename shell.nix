# The dev shell as a plain nix-shell entry point, not a flake devShell: `nix
# develop .` copies the whole checkout to the store on every entry, and a git
# flake cannot see an unadded file until `git add`. `nix-shell` evaluates here
# in place, so imports ./.tack resolves the pins locally and copies nothing.
let
  pins = import ./.tack;
  # Same shape as flake.nix: lean-nvim is a `fetch` pin, so a bare store path,
  # while the overlay wants src.lastModifiedDate.
  inputs =
    pins
    // {
      lean-nvim = builtins.fetchTree {
        type = "github";
        inherit (pins._meta.lean-nvim) owner repo rev narHash lastModified;
      };
    };
  system = builtins.currentSystem;
  neovim-overlay = import ./nix/neovim-overlay.nix {inherit inputs;};
  pkgs = import inputs.nixpkgs {
    inherit system;
    overlays = [neovim-overlay inputs.gen-luarc.overlays.default];
  };
in
  pkgs.mkShell {
    name = "nvim-devShell";
    buildInputs = with pkgs; [
      # Tools for Lua and Nix development, useful for editing files in this repo
      nvim-dev
      nil # nix LSP
      nodejs
      stylua
      lua-language-server
      luajitPackages.luacheck
    ];
    shellHook = ''
      # symlink the .luarc.json generated in the overlay
      ln -fs ${pkgs.nvim-luarc-json} .luarc.json
      # allow quick iteration of lua configs
      ln -Tfns $PWD/nvim ~/.config/nvim-dev
    '';
  }
