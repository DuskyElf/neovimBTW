-- Lean 4 support via lean.nvim (LSP + infoview + unicode abbreviations).
-- The plugin ships its own lsp/leanls.lua, it calls vim.lsp.enable
-- itself, so here we only set globals before it loads.
vim.g.lean_config = { mappings = true }
