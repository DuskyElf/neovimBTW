-- Mojo language server (requires `mojo-lsp-server` on PATH,
-- installed via Modular's pixi/magic toolchain).
vim.lsp.config('mojo', {
  cmd = { 'mojo-lsp-server' },
  filetypes = { 'mojo' },
  root_markers = { { 'pixi.toml', 'pixi.lock' }, { '.git' } },
  capabilities = require('user.lsp').make_client_capabilities(),
})

vim.lsp.enable('mojo')
