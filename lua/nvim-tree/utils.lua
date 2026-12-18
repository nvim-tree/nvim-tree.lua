local config = require("nvim-tree.config")
local bit = require("bit") -- an implementation is always available even when not provided by LuaJIT, see :help lua-luajit

local M = {
  debouncers = {},
}

---@param haystack string
---@param needle string
---@return boolean
function M.str_find(haystack, needle)
  return vim.fn.stridx(haystack, needle) ~= -1
end

local path_separator = package.config:sub(1, 1)
---@param paths string[]
---@return string
function M.path_join(paths)
  return table.concat(vim.tbl_map(M.path_remove_trailing, paths), path_separator)
end

---@param path string
---@return fun(): string
function M.path_split(path)
  return path:gmatch("[^" .. path_separator .. "]+" .. path_separator .. "?")
end

--- Get the basename of the given path.
---@param path string
---@return string
function M.path_basename(path)
  path = M.path_remove_trailing(path)
  local i = path:match("^.*()" .. path_separator)
  if not i then
    return path
  end
  return path:sub(i + 1, #path)
end

--- Check if there are parentheses before brackets, it causes problems for windows.
--- Refer to issue #2862 and #2961 for more details.
local function has_parentheses_and_brackets(path)
  local _, i_parentheses = path:find("(", 1, true)
  local _, i_brackets = path:find("[", 1, true)
  if i_parentheses and i_brackets then
    return true
  end
  return false
end

--- Path normalizations for windows only
local function win_norm_path(path)
  if path == nil then
    return path
  end
  local norm_path = path
  -- Normalize for issue #2862 and #2961
  if has_parentheses_and_brackets(norm_path) then
    norm_path = norm_path:gsub("/", "\\")
  end
  -- Normalize the drive letter
  norm_path = norm_path:gsub("^%l:", function(drive)
    return drive:upper()
  end)
  return norm_path
end

--- Get a path relative to another path.
---@param path string
---@param relative_to string|nil
---@return string
function M.path_relative(path, relative_to)
  if relative_to == nil then
    return path
  end

  local norm_path = path
  if config.os.windows then
    norm_path = win_norm_path(norm_path)
  end

  local _, r = norm_path:find(M.path_add_trailing(relative_to), 1, true)
  local p = norm_path
  if r then
    -- take the relative path starting after '/'
    -- if somehow given a completely matching path,
    -- returns ""
    p = norm_path:sub(r + 1)
  end
  return p
end

---@param path string
---@return string
function M.path_add_trailing(path)
  if path:sub(-1) == path_separator then
    return path
  end

  return path .. path_separator
end

---@param path string
---@return string
function M.path_remove_trailing(path)
  local p, _ = path:gsub(path_separator .. "$", "")
  return p
end

M.path_separator = path_separator

---@param extmarks vim.api.keyset.get_extmark_item[] as per vim.api.nvim_buf_get_extmarks
---@return number
function M.extmarks_length(extmarks)
  local length = 0
  for _, extmark in ipairs(extmarks) do
    local details = extmark[4]
    if details and details.virt_text then
      for _, text in ipairs(details.virt_text) do
        length = length + vim.fn.strchars(text[1])
      end
    end
  end
  return length
end

M.default_format_hidden_count = function(hidden_count, simple)
  local parts = {}
  local total_count = 0
  for reason, count in pairs(hidden_count) do
    total_count = total_count + count
    if count > 0 then
      table.insert(parts, reason .. ": " .. tostring(count))
    end
  end

  local hidden_count_string = table.concat(parts, ", ") -- if empty then is "" (empty string)
  if simple then
    hidden_count_string = ""
  end
  if total_count > 0 then
    return "(" .. tostring(total_count) .. (simple and " hidden" or " total ") .. hidden_count_string .. ")"
  end
  return nil
end

function M.rename_loaded_buffers(old_path, new_path)
  -- delete new if it exists
  for _, buf in pairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(buf) then
      local buf_name = vim.api.nvim_buf_get_name(buf)
      if buf_name == new_path then
        vim.api.nvim_buf_delete(buf, { force = true })
      end
    end
  end

  -- rename old to new
  for _, buf in pairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(buf) then
      local buf_name = vim.api.nvim_buf_get_name(buf)
      local exact_match = buf_name == old_path
      local child_match = (buf_name:sub(1, #old_path) == old_path and buf_name:sub(#old_path + 1, #old_path + 1) == path_separator)
      if exact_match or child_match then
        vim.api.nvim_buf_set_name(buf, new_path .. buf_name:sub(#old_path + 1))
        -- to avoid the 'overwrite existing file' error message on write for
        -- normal files
        local buftype = vim.api.nvim_get_option_value("buftype", { buf = buf })

        if buftype == "" then
          vim.api.nvim_buf_call(buf, function()
            vim.cmd("silent! write!")
            vim.cmd("edit")
          end)
        end
      end
    end
  end
end

local is_windows_drive = function(path)
  return (config.os.windows) and (path:match("^%a:\\$") ~= nil)
end

---@param path string path to file or directory
---@return boolean
function M.file_exists(path)
  if not (config.os.windows or config.os.wsl) then
    -- strip trailing slash to ensure both files and directories are matched
    path = path:gsub("/$", "", 1)

    local _, error = vim.uv.fs_stat(path)
    return error == nil
  end

  -- Windows is case-insensetive, but case-preserving
  -- If a file's name is being changed into itself
  -- with different casing, windows will falsely
  -- report that file is already existing, so a hand-rolled
  -- implementation of checking for existance is needed.
  -- Same holds for WSL, since it can sometimes
  -- access Windows files directly.
  -- For more details see (#3117).

  if is_windows_drive(path) then
    return vim.fn.isdirectory(path) == 1
  end

  local parent = vim.fn.fnamemodify(path, ":h")
  local filename = vim.fn.fnamemodify(path, ":t")

  local handle = vim.uv.fs_scandir(parent)
  if not handle then
    -- File can not exist if its parent directory does not exist
    return false
  end

  while true do
    local name, _ = vim.uv.fs_scandir_next(handle)
    if not name then
      break
    end
    if name == filename then
      return true
    end
  end

  return false
end

---@param path string
---@return string
function M.canonical_path(path)
  if config.os.windows and path:match("^%a:") then
    return path:sub(1, 1):upper() .. path:sub(2)
  end
  return path
end

--- Escapes special characters in string for windows, refer to issue #2862 and #2961 for more details.
local function escape_special_char_for_windows(path)
  if has_parentheses_and_brackets(path) then
    return path:gsub("\\", "/"):gsub("/ ", "\\ ")
  end
  return path:gsub("%(", "\\("):gsub("%)", "\\)")
end

--- Escapes special characters in string if windows else returns unmodified string.
---@param path string
---@return string|nil
function M.escape_special_chars(path)
  if path == nil then
    return path
  end
  return config.os.windows and escape_special_char_for_windows(path) or path
end

local function round(value)
  -- Amount of digits to round to after floating point.
  local digits = 2
  local round_number = 10 ^ digits
  return math.floor((value * round_number) + 0.5) / round_number
end

function M.format_bytes(bytes)
  local units = { "B", "K", "M", "G", "T", "P", "E", "Z", "Y" }
  local i = "i" -- bInary

  bytes = math.max(bytes, 0)
  local pow = math.floor((bytes and math.log(bytes) or 0) / math.log(1024))
  pow = math.min(pow, #units)

  local value = round(bytes / (1024 ^ pow))

  pow = pow + 1

  -- units[pow] == nil when size == 0 B or size >= 1024 YiB
  if units[pow] == nil or pow == 1 then
    if bytes < 1024 then
      return bytes .. " " .. units[1]
    else
      -- Use the biggest adopted multiple of 2 instead of bytes.
      value = round(bytes / (1024 ^ (#units - 1)))
      -- For big numbers decimal part is not useful.
      return string.format("%.0f %s%s%s", value, units[#units], i, units[1])
    end
  else
    return value .. " " .. units[pow] .. i .. units[1]
  end
end

function M.key_by(tbl, key)
  local keyed = {}
  for _, val in ipairs(tbl) do
    if val[key] then
      keyed[val[key]] = val
    end
  end
  return keyed
end

function M.bool_record(tbl, key)
  local keyed = {}
  for _, val in ipairs(tbl) do
    keyed[val[key]] = true
  end
  return keyed
end

local function timer_stop_close(timer)
  if timer:is_active() then
    timer:stop()
  end
  if not timer:is_closing() then
    timer:close()
  end
end

---Execute callback timeout ms after the latest invocation with context.
---Waiting invocations for that context will be discarded.
---Invocation will be rescheduled while a callback is being executed.
---Caller must ensure that callback performs the same or functionally equivalent actions.
---
---@param context string identifies the callback to debounce
---@param timeout number ms to wait
---@param callback function to execute on completion
function M.debounce(context, timeout, callback)
  -- all execution here is done in a synchronous context; no thread safety required

  M.debouncers[context] = M.debouncers[context] or {}
  local debouncer = M.debouncers[context]

  -- cancel waiting or executing timer
  if debouncer.timer then
    timer_stop_close(debouncer.timer)
  end

  local timer = vim.uv.new_timer()
  if not timer then
    return
  end
  debouncer.timer = timer
  timer:start(timeout, 0, function()
    timer_stop_close(timer)

    -- reschedule when callback is running
    if debouncer.executing then
      M.debounce(context, timeout, callback)
      return
    end

    -- call back at a safe time
    debouncer.executing = true
    vim.schedule(function()
      callback()
      debouncer.executing = false

      -- no other timer waiting
      if debouncer.timer == timer then
        M.debouncers[context] = nil
      end
    end)
  end)
end

---@param path string
---@return integer|nil
---@return integer|nil
function M.get_win_buf_from_path(path)
  for _, w in pairs(vim.api.nvim_tabpage_list_wins(0)) do
    local b = vim.api.nvim_win_get_buf(w)
    if vim.api.nvim_buf_get_name(b) == path then
      return w, b
    end
  end
  return nil, nil
end

function M.clear_prompt()
  if vim.opt.cmdheight._value ~= 0 then
    vim.cmd("normal! :")
  end
end

--- Return a new table with values from array
---@param array table
---@return table
function M.array_shallow_clone(array)
  local to = {}
  for _, v in ipairs(array) do
    table.insert(to, v)
  end
  return to
end

--- Remove and return item from array if present.
---@param array table
---@param item any
---@return any|nil removed
function M.array_remove(array, item)
  if not array then
    return nil
  end
  for i, v in ipairs(array) do
    if v == item then
      table.remove(array, i)
      return v
    end
  end
end

---@param array table
---@return table
function M.array_remove_nils(array)
  return vim.tbl_filter(function(v)
    return v ~= nil
  end, array)
end

--- Is the buffer named NvimTree_[0-9]+ a tree? filetype is "NvimTree" or not readable file.
--- This is cheap, as the readable test should only ever be needed when resuming a vim session.
---@param bufnr number|nil may be 0 or nil for current
---@return boolean
function M.is_nvim_tree_buf(bufnr)
  if bufnr == nil then
    bufnr = 0
  end
  if vim.api.nvim_buf_is_valid(bufnr) then
    local bufname = vim.api.nvim_buf_get_name(bufnr)
    if vim.fn.fnamemodify(bufname, ":t"):match("^NvimTree_[0-9]+$") then
      if vim.bo[bufnr].filetype == "NvimTree" then
        return true
      elseif vim.fn.filereadable(bufname) == 0 then
        return true
      end
    end
  end
  return false
end

---File has any ugw executable bit set, excluding special
---@param stat uv.fs_stat.result?
---@return boolean
function M.is_executable(stat)
  if config.os.windows or config.os.wsl then
    --- executable detection on windows is buggy and not performant hence it is disabled
    return false
  elseif stat and bit and bit.band then
    -- mask executable only, no special ---x--x--x
    return bit.band(stat.mode, 73) > 0
  else
    return false
  end
end

---List of all option info/values
---@param opts vim.api.keyset.option passed directly to vim.api.nvim_get_option_info2 and vim.api.nvim_get_option_value
---@param was_set boolean filter was_set
---@return { info: vim.api.keyset.get_option_info, val: any }[]
function M.enumerate_options(opts, was_set)
  local res = {}

  local infos = vim.tbl_filter(function(info)
    if opts.buf and info.scope ~= "buf" then
      return false
    elseif opts.win and info.scope ~= "win" then
      return false
    else
      return true
    end
  end, vim.api.nvim_get_all_options_info())

  for _, info in vim.spairs(infos) do
    local _, info2 = pcall(vim.api.nvim_get_option_info2, info.name, opts)
    if not was_set or info2.was_set then
      local val = pcall(vim.api.nvim_get_option_value, info.name, opts)
      table.insert(res, { info = info2, val = val })
    end
  end

  return res
end

---Filter out nodes that are descendants of other nodes in the list.
---When a directory is selected along with its children, only the directory needs to be operated on.
---@param nodes Node[]
---@return Node[]
function M.filter_descendant_nodes(nodes)
  return vim.tbl_filter(function(node)
    local parent = node.parent
    while parent do
      if vim.tbl_contains(nodes, parent) then
        return false
      end
      parent = parent.parent
    end
    return true
  end, nodes)
end

---Build confirmation prompt strings based on default_yes config.
---@param prompt_select string
---@param default_yes boolean
---@return string prompt_input
---@return string[] items_short
---@return string[] items_long
function M.confirm_prompt(prompt_select, default_yes)
  if default_yes then
    return prompt_select .. " Y/n: ", { "", "n" }, { "Yes", "No" }
  else
    return prompt_select .. " y/N: ", { "", "y" }, { "No", "Yes" }
  end
end

---Check if the current mode is visual or select (v, V, CTRL-V, s, S, CTRL-S).
---@return boolean
function M.is_visual_mode()
  local mode = vim.api.nvim_get_mode().mode
  local visual_modes = {
    v = true,
    V = true,
    ["\22"] = true, -- \22 is CTRL-V
    s = true,
    S = true,
    ["\19"] = true, -- \19 is CTRL-S
  }
  return visual_modes[mode] == true or false
end

---Exit visual mode synchronously.
function M.exit_visual_mode()
  local esc = vim.api.nvim_replace_termcodes("<Esc>", true, false, true)
  vim.api.nvim_feedkeys(esc, "nx", false)
end

---Get the visual selection range nodes, exiting visual mode.
---@param opts? { should_exit?: boolean, use_native?: boolean }
---@return Node[]?
function M.get_visual_nodes(opts)
  opts = opts and opts or {}

  local explorer = require("nvim-tree.core").get_explorer()
  if not explorer then
    return nil
  end
  local start_line = vim.fn.line(opts.use_native == true and "'<" or "v")
  local end_line = vim.fn.line(opts.use_native == true and "'>" or ".")
  if start_line > end_line then
    start_line, end_line = end_line, start_line
  end
  local nodes = explorer:get_nodes_in_range(start_line, end_line)

  if opts.should_exit ~= false then
    M.exit_visual_mode()
  end
  return nodes
end

return M
