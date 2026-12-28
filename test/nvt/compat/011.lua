-- 0.11 compatibility hacks
-- these are extremely fragile, however we don't expect 0.11 to change
print("applying 0.11 compatibility")

local n = require("test.functional.testnvim")()
local compat_util = require("test.nvt.compat.compat_util")

--inject nvim-tree into test runner via package path instead of runtime path, which is not available in the runner context
package.path =
  vim.uv.cwd() .. "/lua/?.lua;" ..
  vim.uv.cwd() .. "/lua/?/init.lua;" ..
  package.path

-- replace 0.11 simple statusline with 0.13+ from testnvim.lua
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

--
-- wrap different message handling, which is incomplete and barely used <= 0.11
--
local Screen = require("test.functional.ui.screen")

-- >= 0.12 msg_clear never occurs in Nvim functional tests except when being explicitly tested:
--  test/functional/ui/messages_spec.lua ui/ext_messages supports intro screen
--  test/functional/ui/messages_spec.lua ui/ext_messages supports global statusline
local screen__handle_msg_clear = Screen._handle_msg_clear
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

--
-- shim in/out expectation changes
--
local screen_expect = Screen.expect
Screen.expect = function(self, expected, attr_ids, ...)
  if type(expected) == "table" then
    -- 0.11 only reports hl_id for prompts, see 3a3484be29
    if expected.cmdline then
      for _, c in ipairs(expected.cmdline) do
        if c.prompt then
          c.hl_id = 0
        end
      end
    end

    -- remove ModeMsg, see 3a3484be29
    if expected.showmode then
      for i, s in ipairs(expected.showmode) do
        expected.showmode[i] = vim.tbl_filter(function(v)
          return v ~= "ModeMsg"
        end, s)
      end
    end

    -- clear empty kind, see 8bdfd286e5
    if expected.messages then
      ---@diagnostic disable-next-line: inject-field hacking a data only class lacking encapsulation
      expected.messages = vim.tbl_filter(function(m)
        return m.kind ~= "empty"
      end, expected.messages)
    end

    -- remove WarningMsg|ErrorMsg, see 3a3484be29
    if expected.messages then
      for _, m in ipairs(expected.messages) do
        for i, c in ipairs(m.content) do
          m.content[i] = vim.tbl_filter(function(v)
            return v ~= "WarningMsg" and v ~= "ErrorMsg"
          end, c)
        end
      end
    end

    -- 0.11 leaves { abort = false } behind after a completed cmdline, >= 0.12 leaves nothing
    -- nil skips the cmdline check entirely on 0.11
    if expected.cmdline and #expected.cmdline == 0 then
      expected.cmdline = nil
    end
  end

  -- call the real Screen:expect
  screen_expect(self, expected, attr_ids, ...)

  -- >= 0.12 Screen:expect resets messages and msg_history once it's done
  screen__handle_msg_clear(self)
  self.msg_history = {}
end
