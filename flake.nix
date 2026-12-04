# Pins live in .tack/: pins.toml states intent, pins.lock.json names the exact
# commits, and `import ./.tack` returns them as flake-shaped inputs. That import
# is the only dependency line here, so this is still a normal flake: `nix build
# .#nvim`, `nix flake show`, and the dotfiles wrapper taking this repo as an
# input all work. The dev shell is shell.nix, see the note there.
{
  description = "Neovim derivation";

  outputs = { self, ... }@args: let
    pins = (import ./.tack) {
      overrides = args.tackOverrides or {};
    };
    # A `fetch` pin is a bare store path, but the overlay reads
    # src.lastModifiedDate off lean-nvim. Fetching the same locked rev through
    # fetchTree gives back the flake-shaped input that `flake = false` used to
    # be, at the same store path.
    inputs =
      pins
      // {
        lean-nvim = builtins.fetchTree {
          type = "github";
          inherit (pins._meta.lean-nvim) owner repo rev narHash lastModified;
        };
      };
    systems = builtins.attrNames inputs.nixpkgs.legacyPackages;
    neovim-overlay = import ./nix/neovim-overlay.nix {inherit inputs;};
  in
    inputs.flake-utils.lib.eachSystem systems (system: let
      pkgs = import inputs.nixpkgs {
        inherit system;
        # 26.11's copilot.lua patches its server path to copilot-language-server,
        # which carries the unfree GitHub-Copilot-License. Narrow predicate, not
        # blanket allowUnfree: this repo is usable on any device.
        config.allowUnfreePredicate =
          pkg:
          builtins.elem (inputs.nixpkgs.lib.getName pkg) [
            "copilot-language-server"
          ];
        overlays = [
          # Import the overlay, so that the final Neovim derivation(s) can be accessed via pkgs.<nvim-pkg>
          neovim-overlay
          # This adds a function can be used to generate a .luarc.json
          # containing the Neovim API all plugins in the workspace directory.
          # The generated file can be symlinked in the devShell's shellHook.
          inputs.gen-luarc.overlays.default
        ];
      };
      shell = pkgs.mkShell {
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
      };
    in {
      packages = rec {
        default = nvim;
        nvim = pkgs.neovimBTW;
      };
      devShells = {
        default = shell;
      };
    })
    // {
      overlays.default = neovim-overlay;
    };
}
