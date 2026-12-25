-- 0.11 compatibility hacks
-- these are fragile, however we don't expect 0.11 to change

-- inject shim for missing test.cmakeconfig.paths
package.path = package.path .. ";" .. vim.uv.cwd() .. "/test/nvt/compat/011/?.lua;"

-- replace hardcoded relative path with absolute VIMRUNTIME, see testnvim.lua 0.13+
-- calling n.clear with args_rm isn't viable as it will change the order and doesn't seem to be able to remove a single --cmd
local n = require("test.functional.testnvim")()
local cmd_from = 'lua dofile("runtime/colors/vim.lua")'
local cmd_to = ("lua dofile(%q)"):format(vim.fs.joinpath(vim.uv.os_getenv("VIMRUNTIME"), "colors/vim.lua"))
local replaced = false
for i, arg in ipairs(n.nvim_argv) do
  if arg == cmd_from then
    n.nvim_argv[i] = cmd_to
    replaced = true
    break
  end
end
assert(replaced, string.format("\n0.11 compat:\nn.nvim_argv --cmd: could not find \n'%s'\n to replace with \n'%s'\n", cmd_from, cmd_to))

-- replace 0.11 simple statusline with 0.12+
cmd_from = n.nvim_set
cmd_to = (
  "set shortmess+=IS background=light noswapfile noautoindent startofline"
  .. " laststatus=1 undodir=. directory=. viewdir=. backupdir=."
  .. " belloff= wildoptions-=pum joinspaces noshowcmd noruler nomore redrawdebug=invalid shada=!,'100,<50,s10,h"
  .. [[ statusline=%<%f\ %{%nvim_eval_statusline('%h%w%m%r',\ {'maxwidth':\ 30}).width\ >\ 0\ ?\ '%h%w%m%r\ '\ :\ ''%}%=%{%\ &showcmdloc\ ==\ 'statusline'\ ?\ '%-10.S\ '\ :\ ''\ %}%{%\ exists('b:keymap_name')\ ?\ '<'..b:keymap_name..'>\ '\ :\ ''\ %}%{%\ &ruler\ ?\ &rulerformat\ :\ ''\ %}]]
  .. " rulerformat=%18(%l,%c%V%=%P%)"
)
replaced = false
for i, arg in ipairs(n.nvim_argv) do
  if arg == cmd_from then
    n.nvim_argv[i] = cmd_to
    replaced = true
    break
  end
end
assert(replaced, string.format("\n0.11 compat:\nn.nvim_argv --cmd: could not find \n'%s'\n to replace with \n'%s'\n", cmd_from, cmd_to))
