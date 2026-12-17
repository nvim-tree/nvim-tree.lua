local n = require("test.functional.testnvim")()
local Screen = require("test.functional.ui.screen")
local nu = require("test.nvt.func.util")


---Globals used within test session context, noted in this test context only for type definition
---@type test.nvt.func.fixtures.Event[]
_G.NVT_FUNCTEST_EVENTS = {}
---@type string[]
_G.NVT_FUNCTEST_CLIPBOARD_LINES = {}

---Extra test specific highlight groups
---@see vim.api.nvim_set_hl
---@alias test.nvt.func.fixtures.HiDefs table<string, vim.api.keyset.highlight>

local M = {

  --- Minimal default screen options for create_session, for considerable performance optimisation
  --- Override as needed via test.functional.ui.screen.Opts.screen_opts
  --- @type test.functional.ui.screen.Opts
  default_screen_opts = {
    ext_linegrid = false,
    ext_multigrid = false,
    ext_popupmenu = false,
    ext_wildmenu = false,
  },
}

---@class (exact) test.nvt.func.fixtures.create_session.Opts
---@field data? string relative path of data directory to copy for test instance cwd
---@field config? nvim_tree.config passed to nvim-tree.setup, deep extends nu.default_config
---@field width? integer default 80
---@field height? integer default 24
---@field hi_defs? test.nvt.func.fixtures.HiDefs additional highlight groups to create and add to attr_ids
---@field screen_opts? test.functional.ui.screen.Opts deep extends M.default_screen_opts

---Create a new neovim functest session with
---- nvim-tree.lua package added
---- fresh test data directory created and cd'd into
---- nvim-tree setup called
---- test specific HL added
---- nvim-tree and test HL attr_ids added
---- dummy clipboard setup
---@param opts? test.nvt.func.fixtures.create_session.Opts
---@return test.functional.ui.screen
function M.create_session(opts)
  opts = opts or {}
  local config = vim.tbl_deep_extend("force", nu.default_config, opts.config or {})
  opts.width = opts.width or 80
  opts.height = opts.height or 24
  local screen_opts = vim.tbl_deep_extend("force", M.default_screen_opts, opts.screen_opts or {})

  -- 0.12 hack: replace hardcoded &rtp under cwd with VIMRUNTIME, see testnvim.lua 0.13+
  -- calling clear with args_rm isn't viable as it will change the order and doesn't seem to be able to remove a single --cmd
  -- this is fragile, however we don't expect 0.12 to change
  if vim.fn.has("nvim-0.13") == 0 then
    for i, arg in ipairs(n.nvim_argv) do
      if arg == 'lua dofile("runtime/colors/vim.lua")' then
        n.nvim_argv[i] = ("lua dofile(%q)"):format(vim.fs.joinpath(vim.env.VIMRUNTIME, "colors/vim.lua"))
      end
    end
  end

  -- instantiate a new session (nvim instance) and its screen
  local args
  if os.getenv("NVT_FUNC_PACKPATH") then
    -- TODO dev-test-plugin remove with functionaltest.sh
    args = {
      "--cmd", "set packpath^=" .. nu.env("NVT_FUNC_PACKPATH"),
      "--cmd", "packadd nvim-tree.lua",
      "--cmd", "set messagesopt=wait:10,history:500",
      "--cmd", "set cmdheight=0",
    }
  else
    args = {
      "--cmd", "set messagesopt=wait:10,history:500",
      "--cmd", "set cmdheight=0",
    }
  end
  n.clear({
    args = args,
  })
  local screen = Screen.new(opts.width, opts.height, screen_opts)

  -- create the test instance cwd
  local cwd = nu.setup_cwd(opts.data)

  -- add the nvim-tree package, setup globals and cd
  n.exec_lua(function(nvim_test_id)
    -- setup globals
    _G.NVT_FUNCTEST_EVENTS = {}
    _G.NVT_FUNCTEST_CLIPBOARD_LINES = {}
    _G._nvim_test_id = nvim_test_id -- used for log file name

    -- test intance dir
    vim.api.nvim_set_current_dir(cwd)

    -- setup nvim-tree with requested config
    require("nvim-tree.commands").setup()
    require("nvim-tree").setup(config)
  end, _G._nvim_test_id)

  -- create attr_ids for all nvim-tree test highlight groups
  M.add_nvt_attr_ids(screen, opts.hi_defs)

  -- instantiate the test clipboard
  M.use_dummy_clipboard()

  return screen
end

---After create_session, execute nvim_tree.setup again, with different config
---@param config? nvim_tree.config passed to nvim-tree.setup, deep extends nu.default_config
function M.nvt_setup(config)
  local c = vim.tbl_deep_extend("force", nu.default_config, config or {})
  n.exec_lua(function()
    require("nvim-tree").setup(c)
  end)
end

---@class (exact) test.nvt.func.fixtures.Event
---@field event_type string value of nvim_tree.api.events.Event
---@field payload table deep copy

---Subscribe to an event, to be recorded in session global NVT_FUNCTEST_EVENTS nvt.functest.event[]
---Assert events via events_received
---@param event_type nvim_tree.api.events.Event [nvim_tree_events_kind]
function M.event_subscribe(event_type)
  n.exec_lua(function()
    local api = require("nvim-tree.api")

    api.events.subscribe(event_type, function(payload)
      table.insert(_G.NVT_FUNCTEST_EVENTS, {
        event_type = event_type,
        payload = vim.deepcopy(payload),
      })
    end)
  end)
end

---Clear all recorded events in NVT_FUNCTEST_EVENTS
function M.events_clear()
  n.exec_lua(function()
    _G.NVT_FUNCTEST_EVENTS = {}
  end)
end

---Setup a dummy clipboard named NVT_FUNCTEST_CLIPBOARD containing the global NVT_FUNCTEST_CLIPBOARD_LINES
function M.use_dummy_clipboard()
  n.exec_lua(function()
    vim.g.clipboard = {
      name = "NVT_FUNCTEST_CLIPBOARD",
      copy = {
        ["+"] = function(lines)
          _G.NVT_FUNCTEST_CLIPBOARD_LINES = lines
        end
      },
      paste = {
        ["+"] = function()
          return _G.NVT_FUNCTEST_CLIPBOARD_LINES
        end
      },
    }
  end)
end

---Set concrete attr_ids for all nvim-tree highlight groups and extra test specific groups
---Must be called after nvim-tree setup
---These groups are uniquely defined in the test context by appearance/init.lua highlight_functest
---@param screen test.functional.ui.screen
---@param hi_defs? test.nvt.func.fixtures.HiDefs
function M.add_nvt_attr_ids(screen, hi_defs)
  local attr_ids = {}

  -- optionally create/override extra highlight groups
  for name, hl in pairs(hi_defs or {}) do
    n.api.nvim_set_hl(0, name, hl)
  end

  -- map attr_ids for all nvim_tree groups and above
  for name, hl in pairs(n.api.nvim_get_hl(0, { create = false, link = true, })) do
    if name:match("^NvimTree.*") or hi_defs and hi_defs[name] then
      attr_ids[name] = { foreground = hl.fg, background = hl.bg, }
    end
  end

  screen:add_extra_attr_ids(attr_ids)
end

---Feed keys synchronously (deferred), blocking the test thread and instance until the instance's main loop is complete.
---This is needed as api-fast input will execute lua callbacks (such as nvim-tree mappings) then execute the next input without waiting for the callback to complete.
---Calls feedkeys() (non-deferred, api-fast) then poke_eventloop() for each input passed.
---See :help api-fast
---@param inputs string[]
function M.feed_sync(inputs)
  for _, v in ipairs(inputs) do
    -- api-fast, does not wait for callbacks or input to complete
    n.feed(v)

    -- defer until complete
    M.poke_eventloop(v)
  end
end

local root_expected_pattern = vim.pesc(nu.root_expected)
local root_expected_grid_pattern = root_expected_pattern .. "(%S*)( *)"
local root_repl = nu.root:gsub("%%", "%%%%")

---Replace nu.root_expected /tmp/nvt_func with the resolved nu.root, for expected paths
---@param str string
---@return string
function M.resolve(str)
  if nu.root == nu.root_expected then
    return str
  end
  return (str:gsub(root_expected_pattern, root_repl))
end

---As per resolve, for screen grids: the padding following each path is reduced to keep the line width
---@param grid string
---@return string
function M.resolve_grid(grid)
  if nu.root == nu.root_expected then
    return grid
  end
  return (grid:gsub(root_expected_grid_pattern, function(rest, pad)
    return nu.root .. rest .. pad:sub(nu.root_delta + 1)
  end))
end

---Maximum time to wait for an instance's main loop to complete, generous for slower environments
M.poke_eventloop_timeout_ms = 5000

---poke_eventloop that fails instead of waiting forever when the instance is blocked e.g. by a hit-enter prompt raised from a scheduled callback
---On timeout <Esc> is sent via the api-fast nvim_input, which is processed even when blocked, until poke_eventloop returns
---@param what? string input that was fed, for the error message
function M.poke_eventloop(what)
  local timed_out = false
  local timer = assert(vim.uv.new_timer())
  timer:start(M.poke_eventloop_timeout_ms, 1000, function()
    timed_out = true
    n.get_session():notify("nvim_input", "<Esc>")
  end)

  n.poke_eventloop()

  timer:stop()
  timer:close()

  if timed_out then
    error(string.format("instance blocked for more than %dms after %s, check for hit-enter or other prompts",
      M.poke_eventloop_timeout_ms, vim.inspect(what or "poke_eventloop")), 2)
  end
end

return M
