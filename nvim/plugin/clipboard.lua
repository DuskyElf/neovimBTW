-- An ssh host has no clipboard to write `"+y` to. The terminal drawing the
-- session does, and it accepts OSC 52 through ssh, so point the registers at it
-- whenever this Neovim runs over ssh. foot allows OSC 52 by default.
local over_ssh = vim.env.SSH_CONNECTION or vim.env.SSH_TTY or vim.env.SSH_CLIENT
if not over_ssh then
  return
end

-- A tmux on this host has its own provider, and it sends a copy on to the
-- terminal it is attached to, so leave it alone.
if vim.env.TMUX then
  return
end

local osc52 = require('vim.ui.clipboard.osc52')

-- A tmux between this Neovim and the terminal forwards a copy but swallows the
-- query a paste needs, leaving it to stall ten seconds. Its terminal is a
-- screen-* or tmux-* one.
local term = vim.env.TERM or ''
local behind_tmux = term:match('^screen') or term:match('^tmux')

local paste = osc52.paste('+')
if behind_tmux then
  paste = function()
    vim.notify('paste cannot cross ssh from inside tmux; use the terminal paste', vim.log.levels.WARN)
    return {} -- an empty list, so a paste inserts nothing; Neovim still says E353
  end
end

vim.g.clipboard = {
  name = 'OSC52',
  copy = { ['+'] = osc52.copy('+'), ['*'] = osc52.copy('*') },
  paste = { ['+'] = paste, ['*'] = paste },
}
