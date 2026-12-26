-- 0.11 compatibility hacks
-- these are extremely fragile, however we don't expect 0.11 to change
print("adding 0.11 compatibility hacks\n")

-- inject shim for missing test.cmakeconfig.paths
package.path = package.path .. ";" .. vim.uv.cwd() .. "/test/nvt/compat/011/?.lua;"

local n = require("test.functional.testnvim")()
local compat_util = require("test.nvt.compat.compat_util")

-- TODO 0.11 functest
-- consolidate with 0.12
-- try and put nvt on rtp

-- replace hardcoded relative path with absolute VIMRUNTIME, see testnvim.lua 0.13+
compat_util.replace_nvim_argv(
  n.nvim_argv,
  "lua dofile(\"runtime/colors/vim.lua\")",
  ("lua dofile(%q)"):format(vim.fs.joinpath(vim.uv.os_getenv("VIMRUNTIME"), "colors/vim.lua"))
)

-- replace 0.11 simple statusline with 0.12+
compat_util.replace_nvim_argv(
  n.nvim_argv,
  n.nvim_set,
  "set shortmess+=IS background=light noswapfile noautoindent startofline"
  .. " laststatus=1 undodir=. directory=. viewdir=. backupdir=."
  .. " belloff= wildoptions-=pum joinspaces noshowcmd noruler nomore redrawdebug=invalid shada=!,'100,<50,s10,h"
  ..
  [[ statusline=%<%f\ %{%nvim_eval_statusline('%h%w%m%r',\ {'maxwidth':\ 30}).width\ >\ 0\ ?\ '%h%w%m%r\ '\ :\ ''%}%=%{%\ &showcmdloc\ ==\ 'statusline'\ ?\ '%-10.S\ '\ :\ ''\ %}%{%\ exists('b:keymap_name')\ ?\ '<'..b:keymap_name..'>\ '\ :\ ''\ %}%{%\ &ruler\ ?\ &rulerformat\ :\ ''\ %}]]
  .. " rulerformat=%18(%l,%c%V%=%P%)"
)

-- wrap different message handling, which is incomplete and barely used <= 0.11
local Screen = require("test.functional.ui.screen")

-- >= 0.12 msg_clear never occurs in Nvim functional tests except when being explicitly tested:
--  test/functional/ui/messages_spec.lua ui/ext_messages supports intro screen
--  test/functional/ui/messages_spec.lua ui/ext_messages supports global statusline
Screen._handle_msg_clear = function()
  -- NOP
end

-- >= 0.12 replace_last is never set in Nvim functional tests except when being explicitly tested:
--  test/functional/ui/messages_spec.lua ui/ext_messages shortmess-=S
-- >= 0.12 history is true or nil
local screen__handle_msg_show = Screen._handle_msg_show
Screen._handle_msg_show = function(self, kind, chunks, _, history)
  screen__handle_msg_show(self, kind, chunks, false, history or nil)
end

-- shim in/out expectation changes
local screen_expect = Screen.expect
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

  -- call the real one
  screen_expect(self, expected, attr_ids, ...)

  -- manually clear messages, unclear how it is done >= 0.12
  self.messages = {}
end
