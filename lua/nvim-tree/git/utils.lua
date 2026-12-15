local log = require("nvim-tree.log")
local utils = require("nvim-tree.utils")
local config = require("nvim-tree.config")

local M = {}

---@type boolean?
local use_cygpath_cached = nil

---true when cygwin enabled and present
---@return boolean
local function use_cygpath()
  if use_cygpath_cached == nil then
    if config.g.git.cygwin_support then
      use_cygpath_cached = vim.fn.executable("cygpath") == 1
    else
      use_cygpath_cached = false
    end
  end
  return use_cygpath_cached
end

--- Execute system command
---@param cmd string[]
---@return string stdout
---@return integer exit code
local function system(cmd)
  local obj = vim.system(cmd):wait(config.g.git.timeout)
  return obj.stdout or "", obj.code
end

--- Retrieve the git toplevel directory
---@param cwd string path
---@return string|nil toplevel absolute path
---@return string|nil git_dir absolute path
function M.get_toplevel(cwd)
  local profile = log.profile_start("git toplevel git_dir %s", cwd)

  -- both paths are absolute
  local cmd = { "git", "-C", cwd, "rev-parse", "--show-toplevel", "--absolute-git-dir" }
  log.line("git", "%s", table.concat(cmd, " "))

  local out, exitCode = system(cmd)

  log.raw("git", out)
  log.profile_end(profile)

  if exitCode ~= 0 or not out or #out == 0 or out:match("fatal") then
    return nil, nil
  end

  local toplevel, git_dir = out:match("([^\n]+)\n+([^\n]+)")
  if not toplevel then
    return nil, nil
  end
  if not git_dir then
    git_dir = utils.path_join({ toplevel, ".git" })
  end

  -- git always returns path with forward slashes
  if vim.fn.has("win32") == 1 then
    -- msys2 git support
    -- cygpath calls must in array format to avoid shell compatibility issues
    if use_cygpath() then
      toplevel = vim.fn.system({ "cygpath", "-w", toplevel })
      if vim.v.shell_error ~= 0 then
        return nil, nil
      end
      -- remove trailing newline(\n) character added by vim.fn.system
      toplevel = toplevel:gsub("\n", "")
      git_dir = vim.fn.system({ "cygpath", "-w", git_dir })
      if vim.v.shell_error ~= 0 then
        return nil, nil
      end
      -- remove trailing newline(\n) character added by vim.fn.system
      git_dir = git_dir:gsub("\n", "")
    end
    toplevel = toplevel:gsub("/", "\\")
    git_dir = git_dir:gsub("/", "\\")
  end

  return toplevel, git_dir
end

---@type table<string, boolean>
local untracked = {}

---@param cwd string
---@return boolean
function M.should_show_untracked(cwd)
  if untracked[cwd] ~= nil then
    return untracked[cwd]
  end

  local profile = log.profile_start("git untracked %s", cwd)

  local cmd = { "git", "-C", cwd, "config", "status.showUntrackedFiles" }
  log.line("git", table.concat(cmd, " "))

  local has_untracked = system(cmd)

  log.raw("git", has_untracked)
  log.profile_end(profile)

  untracked[cwd] = vim.trim(has_untracked) ~= "no"
  return untracked[cwd]
end

---@param t table<string|integer, boolean>?
---@param k string|integer
---@return table
local function nil_insert(t, k)
  t = t or {}
  t[k] = true
  return t
end

---Parent directory, using the same separators as toplevel
---@param path string absolute
---@return string
local function parent_dir(path)
  local parent = vim.fn.fnamemodify(path, ":h")

  -- fnamemodify may return forward slashes on windows, depending on nvim version and 'shellslash'
  if vim.fn.has("win32") == 1 then
    parent = parent:gsub("/", "\\")
  end

  return parent
end

---@param project_files nvim_tree.git.ProjectFiles
---@param cwd string|nil
---@return nvim_tree.git.ProjectDirs
function M.project_files_to_project_dirs(project_files, cwd)
  ---@type nvim_tree.git.ProjectDirs
  local project_dirs = {}

  project_dirs.direct = {}
  for p, s in pairs(project_files) do
    if s ~= "!!" then
      local modified = parent_dir(p)
      project_dirs.direct[modified] = nil_insert(project_dirs.direct[modified], s)
    end
  end

  project_dirs.indirect = {}
  for dirname, statuses in pairs(project_dirs.direct) do
    for s, _ in pairs(statuses) do
      local modified = dirname
      while modified ~= cwd do
        local parent = parent_dir(modified)
        if parent == modified then
          -- filesystem root: "/", "C:\\" etc.
          break
        end
        modified = parent
        project_dirs.indirect[modified] = nil_insert(project_dirs.indirect[modified], s)
      end
    end
  end

  for _, d in pairs(project_dirs) do
    for dirname, statuses in pairs(d) do
      local new_statuses = {}
      for s, _ in pairs(statuses) do
        table.insert(new_statuses, s)
      end
      d[dirname] = new_statuses
    end
  end

  return project_dirs
end

---Git file status for an absolute path
---@param parent_ignored boolean
---@param project nvim_tree.git.Project?
---@param path string
---@param path_fallback string? alternative file path when no other file status
---@return nvim_tree.git.Status
function M.git_status_file(parent_ignored, project, path, path_fallback)
  ---@type nvim_tree.git.Status
  local ns

  if parent_ignored then
    ns = {
      file = "!!"
    }
  elseif project and project.files then
    ns = {
      file = project.files[path] or project.files[path_fallback]
    }
  else
    ns = {}
  end

  return ns
end

---Git file and directory status for an absolute path
---@param parent_ignored boolean
---@param project nvim_tree.git.Project?
---@param path string
---@param path_fallback string? alternative file path when no other file status
---@return nvim_tree.git.Status?
function M.git_status_dir(parent_ignored, project, path, path_fallback)
  ---@type nvim_tree.git.Status?
  local ns

  if parent_ignored then
    ns = {
      file = "!!"
    }
  elseif project then
    ns = {
      file = project.files and (project.files[path] or project.files[path_fallback]),
      dir  = project.dirs and {
        direct   = project.dirs.direct and project.dirs.direct[path],
        indirect = project.dirs.indirect and project.dirs.indirect[path],
      },
    }
  end

  return ns
end

return M
