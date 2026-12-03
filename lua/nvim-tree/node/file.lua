local api = require("nvim-tree.api")
local git_utils = require("nvim-tree.git.utils")
local icons = require("nvim-tree.renderer.components.devicons")
local utils = require("nvim-tree.utils")

local Node = require("nvim-tree.node")

local PICTURE_MAP = {
  jpg = true,
  jpeg = true,
  png = true,
  gif = true,
  webp = true,
  jxl = true,
}

---@class (exact) FileNode: Node
---@field extension string
local FileNode = Node:extend()

---@class FileNode
---@overload fun(args: NodeArgs): FileNode

---@protected
---@param args NodeArgs
function FileNode:new(args)
  FileNode.super.new(self, args)

  self.api_node_class = api.FileNode
  self.type           = "file"
  self.extension      = string.match(args.name, ".?[^.]+%.(.*)") or ""
  self.executable     = utils.is_executable(args.fs_stat)
end

---api node constructor
---@param api_node_uid_map? ApiNodeUidMap
---@param node FileNode
function api.FileNode:new(node, api_node_uid_map)
  if not node then
    return
  end

  api.FileNode.super.new(self, node, api_node_uid_map)

  self.extension = node.extension
end

function FileNode:destroy()
  Node.destroy(self)
end

---Update the GitStatus of the file
---@param parent_ignored boolean
---@param project nvim_tree.git.Project?
function FileNode:update_git_status(parent_ignored, project)
  self.git_status = git_utils.git_status_file(parent_ignored, project, self.absolute_path, nil)
end

---@return nvim_tree.git.XY[]?
function FileNode:get_git_xy()
  if not self.git_status then
    return nil
  end

  return self.git_status.file and { self.git_status.file }
end

---@return nvim_tree.api.highlighted_string icon
function FileNode:highlighted_icon()
  if not self.explorer.opts.renderer.icons.show.file then
    return self:highlighted_icon_empty()
  end

  local str, hl

  -- devicon if enabled and available, fallback to default
  if self.explorer.opts.renderer.icons.web_devicons.file.enable then
    str, hl = icons.get_icon(self.name, nil, { default = true })
    if not self.explorer.opts.renderer.icons.web_devicons.file.color then
      hl = nil
    end
  end

  -- default icon from opts
  if not str then
    str = self.explorer.opts.renderer.icons.glyphs.default
  end

  -- default hl
  if not hl then
    hl = "NvimTreeFileIcon"
  end

  return { str = str, hl = { hl } }
end

---@return nvim_tree.api.highlighted_string name
function FileNode:highlighted_name()
  local hl
  if vim.tbl_contains(self.explorer.opts.renderer.special_files, self.absolute_path) or vim.tbl_contains(self.explorer.opts.renderer.special_files, self.name) then
    hl = "NvimTreeSpecialFile"
  elseif self.executable then
    hl = "NvimTreeExecFile"
  elseif PICTURE_MAP[self.extension] then
    hl = "NvimTreeImageFile"
  end

  return { str = self.name, hl = { hl } }
end

---Update the executable status based on stat
---@param stat uv.fs_stat.result
function FileNode:update_fs_stat(stat)
  self.fs_stat = stat
  self.executable = utils.is_executable(self.fs_stat)
end

return FileNode
