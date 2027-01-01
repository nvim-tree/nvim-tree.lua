local core = require("nvim-tree.core")
local utils = require("nvim-tree.utils")
local events = require("nvim-tree.events")
local notify = require("nvim-tree.notify")
local config = require("nvim-tree.config")
local lib = require("nvim-tree.lib")

local find_file = require("nvim-tree.actions.finders.find-file").fn

local DirectoryNode = require("nvim-tree.node.directory")

local M = {
  config = {},
}

---@param iter function iterable
---@return integer
local function get_num_nodes(iter)
  local i = 0
  for _ in iter do
    i = i + 1
  end
  return i
end

local ALLOWED_MODIFIERS = {
  [":p"] = true,
  [":p:h"] = true,
  [":t"] = true,
  [":t:r"] = true,
}

local function err_fmt(from, to, reason)
  return string.format("Cannot rename %s -> %s: %s", from, to, reason)
end

local function rename_file_exists(from, to)
  if not config.os.macos then
    return utils.file_exists(to)
  end

  if string.lower(from) == string.lower(to) then
    return false
  end

  return utils.file_exists(to)
end

---@param node Node
---@param to string
---@param opts? { notify?: boolean }
function M.rename(node, to, opts)
  opts = opts and opts or {}
  local notify_from = notify.render_path(node.absolute_path)
  local notify_to = notify.render_path(to)

  if rename_file_exists(node.absolute_path, to) then
    notify.warn(err_fmt(notify_from, notify_to, "file already exists"))
    return
  end

  -- create a folder for each path element if the folder does not exist
  local idx = 0
  local path_to_create = ""

  local num_nodes = get_num_nodes(utils.path_split(utils.path_remove_trailing(to)))
  local is_error = false
  for path in utils.path_split(to) do
    idx = idx + 1

    local p = utils.path_remove_trailing(path)
    if #path_to_create == 0 and vim.fn.has("win32") == 1 then
      path_to_create = utils.path_join({ p, path_to_create })
    else
      path_to_create = utils.path_join({ path_to_create, p })
    end

    if idx == num_nodes then
      events._dispatch_will_rename_node(node.absolute_path, to)
      local success, err = vim.uv.fs_rename(node.absolute_path, to)

      if not success then
        notify.warn(err_fmt(notify_from, notify_to, err))
        return
      end
    elseif not rename_file_exists(node.absolute_path, path_to_create) then
      local success = vim.uv.fs_mkdir(path_to_create, 493)
      if not success then
        notify.error("Could not create folder " .. notify.render_path(path_to_create))
        is_error = true
        break
      end
      is_error = false
    end
  end

  if not is_error then
    if opts.notify ~= false then
      notify.info(string.format("%s -> %s", notify_from, notify_to))
    end
    utils.rename_loaded_buffers(node.absolute_path, to)
    events._dispatch_node_renamed(node.absolute_path, to)
  end
end

---@param node Node
---@param modifier? string
local function prompt_to_rename(node, modifier)
  if not modifier or type(modifier) ~= "string" then
    modifier = ":t"
  end

  local explorer = core.get_explorer()
  if not explorer then
    return
  end

  if type(node) ~= "table" then
    local node_at_cursor = explorer:get_node_at_cursor()
    if not node_at_cursor then
      return
    end
    node = node_at_cursor
  end

  -- support for only specific modifiers have been implemented
  if not ALLOWED_MODIFIERS[modifier] then
    notify.warn("Modifier " .. vim.inspect(modifier) .. " is not in allowed list : " .. table.concat(ALLOWED_MODIFIERS, ","))
    return
  end

  local dir = node:as(DirectoryNode)
  if dir then
    node = dir:last_group_node()
  end
  if node.name == ".." then
    return
  end

  local namelen = node.name:len()
  local directory = node.absolute_path:sub(0, namelen * -1 - 1)
  local default_path
  local prepend = ""
  local append = ""
  default_path = vim.fn.fnamemodify(node.absolute_path, modifier)
  if modifier:sub(0, 2) == ":t" then
    prepend = directory
  end
  if modifier == ":t:r" then
    local extension = vim.fn.fnamemodify(node.name, ":e")
    append = extension:len() == 0 and "" or "." .. extension
  end
  if modifier == ":p:h" then
    default_path = default_path .. "/"
  end

  local input_opts = {
    prompt = "Rename to ",
    default = default_path,
    completion = "file",
  }

  vim.ui.input(input_opts, function(new_file_path)
    utils.clear_prompt()
    if not new_file_path or #new_file_path == 0 then
      return
    end

    local full_new_path = prepend .. new_file_path .. append

    M.rename(node, full_new_path)
    -- reload regardless of watchers, as they may not deliver events in time e.g. macOS
    explorer:reload_explorer()

    find_file(utils.path_remove_trailing(full_new_path))
  end)
end

---@param node Node
function M.rename_node(node)
  prompt_to_rename(node, ":t")
end

---@param node Node
function M.rename_sub(node)
  prompt_to_rename(node, ":p:h")
end

---@param node Node
function M.rename_basename(node)
  prompt_to_rename(node, ":t:r")
end

---@param node Node
function M.rename_full(node)
  prompt_to_rename(node, ":p")
end

---@param nodes Node[]
---@param old_part string
---@param new_part string
function M.bulk_rename(nodes, old_part, new_part)
  local prompt_select = string.format("Substitute '%s' for '%s' in %s files?", old_part, new_part, #nodes)

  lib.prompt(prompt_select .. " Y/n: ", prompt_select, ({ "", "y" }), { "No", "Yes" }, "nvimtree_bulk_rename", function(answer)
    utils.clear_prompt()
    if answer == "n" then return end

    for _, node in ipairs(nodes) do
      local new_name = node.name:gsub(old_part, new_part)
      local new_full_path = vim.fn.fnamemodify(node.absolute_path, ":h") .. "/" .. new_name
      M.rename(node, new_full_path, { notify = false })
    end

    notify.info(string.format("%s nodes substituted from %s -> %s", #nodes, old_part, new_part))
  end)
end

return M
