local nu = require("test.nvt.func.util")

-- match the test screen setup: <Leader>r to reapply if the terminal is not cooperating
local function screen_setup()
  vim.o.columns = 80
  vim.o.lines = 24
  vim.o.cmdheight = 0
end

---dump the screen to /tmp/nvt_live_dump.txt: <Leader>u
---grid:
--- always present, suitable for Screen:expect grid
--- pipe is appended to each line
--- caret is inserted at the cursor position
--- identical lines collapsed with "*n" appended
---messages:
--- only if messages exist
--- rendered as a table suitable for Screen:expect messages
---paths:
--- resolved test root e.g. /private/tmp/nvt_func is written as /tmp/nvt_func
--- wrapped in nf.resolve or nf.resolve_grid when present
local function live_dump()
  local dump_path = "/tmp/nvt_live_dump.txt"

  ---Capture all screen lines with caret at cursor and pipe appended
  ---@return string[]
  local function cap_grid()
    -- absolute cursor position
    local cursor = { col = vim.fn.screencol(), row = vim.fn.screenrow(), }

    -- capture all screen lines
    local lines = {}
    for row = 1, vim.o.lines do
      local line = ""
      for col = 1, vim.o.columns do
        if row == cursor.row and col == cursor.col then
          line = line .. "^"
        end
        line = line .. vim.fn.screenstring(row, col)
      end
      lines[row] = line .. "|"
    end

    return lines
  end

  ---Render the screen grid for Screen:expect grid with identical lines compressed
  ---@return string[]
  local function render_grid()
    -- reset the status line to remove unwanted messages that tests shouldn't see
    vim.api.nvim__redraw({ flush = true, statusline = true, })

    local grid = cap_grid()

    local has_root = false
    for i, line in ipairs(grid) do
      grid[i] = nu.unresolve_grid(line)
      has_root = has_root or grid[i]:find(nu.root_expected, 1, true) ~= nil
    end

    local ret = {}
    local n = 0

    table.insert(ret, "attr_ids = {},")
    table.insert(ret, has_root and "grid = nf.resolve_grid([[" or "grid = [[")

    for i = 1, #grid + 1 do
      if grid[i - 1] == grid[i] then
        n = n + 1
      else
        if n > 0 then
          table.insert(ret, grid[i - 1] .. "*" .. n + 1)
        else
          table.insert(ret, grid[i - 1])
        end
        n = 0
      end
    end

    table.insert(ret, has_root and "]])," or "]],")

    return ret
  end

  ---Render messages suitable for Screen:expect messages
  ---@return string[] empty when no messages
  local function render_messages()
    local rendered = {}

    local out = vim.api.nvim_exec2("silent messages", { output = true }).output
    if not out or #out == 0 then
      return rendered
    end

    table.insert(rendered, "messages = {")

    for m in string.gmatch(out, "[^\n]+") do
      m = nu.unresolve(m)
      local content = string.format(m:find(nu.root_expected, 1, true) and 'nf.resolve("%s")' or '"%s"', m)
      table.insert(rendered, string.format("{ content = { { %s } }, history = true, kind = \"echomsg\", },", content))
    end

    table.insert(rendered, "},")

    return rendered
  end

  local lines = {}

  -- maybe messages
  vim.list_extend(lines, render_messages())

  -- always grid
  vim.list_extend(lines, render_grid())

  -- dump to file
  vim.fn.writefile(lines, dump_path)
  vim.api.nvim_command("echo 'dumped screen to " .. dump_path .. "'")

  -- try to open it
  vim.ui.open(dump_path)
end

-- set the screen to match tests
screen_setup()

-- use dark background for readability under dark and light
vim.o.background = "dark"

-- test instance cwd
local cwd = nu.setup_cwd(os.getenv("NVT_DIR_LIVE"))
vim.api.nvim_set_current_dir(cwd)

local config = vim.tbl_deep_extend("force", nu.default_config, {
  -- add test specific setup here
})
require("nvim-tree").setup(config)

-- mappings
vim.keymap.set("n", "<Leader>u", live_dump)
vim.keymap.set("n", "<Leader>r", screen_setup)
vim.keymap.set("n", "<Leader>o", require("nvim-tree.api").tree.open)
