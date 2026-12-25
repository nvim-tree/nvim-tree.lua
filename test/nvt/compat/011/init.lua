-- 0.11 compatibility hacks
-- these are fragile, however we don't expect 0.11 to change

-- TODO 0.11 functest
-- consolidate with 0.12
-- messages missing
-- shim in missing vim.fn.mkdir, vim.fn.has etc. - maybe -ll
-- try and put nvt on rtp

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

-- shim in/out expectation changes
local Screen = require("test.functional.ui.screen")
local screen_expect_wrapped = Screen.expect
Screen.expect = function(self, expected, attr_ids, ...)
  if expected then
    -- inject hl_id when not abort, removed at 3a3484be29
    if expected.cmdline then
      for _, c in ipairs(expected.cmdline) do
        if not c.abort then
          c.hl_id = 0
        end
      end
    end

    -- remove ModeMsg, added at 3a3484be29
    if expected.showmode then
      for i, s in ipairs(expected.showmode) do
        expected.showmode[i] = vim.tbl_filter(function(v)
          return v ~= "ModeMsg"
        end, s)
      end
    end

    -- remove empty kind, added at 8bdfd286e5
    if expected.messages then
      for i, m in ipairs(expected.messages) do
        if m.kind == "empty" then
          expected.messages[i] = nil
        end
      end
    end

    -- remove WarningMsg|ErrorMsg, added at 3a3484be29
    if expected.messages then
      for _, m in ipairs(expected.messages) do
        for i, c in ipairs(m.content) do
          m.content[i] = vim.tbl_filter(function(v)
            return v ~= "WarningMsg" and v ~= "ErrorMsg"
          end, c)
        end
      end
    end

    -- remove empty cmdline, reason not clear
    if expected.cmdline and #expected.cmdline == 0 then
      expected.cmdline = nil
    end
  end

  screen_expect_wrapped(self, expected, attr_ids, ...)
end
