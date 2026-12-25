---General test utils that to not require test infra, for use by tests and live

local root_expected = "/tmp/nvt_func"
local root = (vim.uv.fs_realpath("/tmp") or "/tmp") .. "/nvt_func"

local M = {
  ---Test instance root directory as written in tests
  ---@type string
  root_expected = root_expected,

  ---Test instance root directory, resolved as /tmp may be a symlink e.g. /private/tmp on macOS
  ---@type string
  root = root,

  ---Length of root less length of root_expected, 0 when /tmp is not a symlink
  ---@type integer
  root_delta = #root - #root_expected,

  ---Default nvim-tree configuration for all functional tests
  ---Individual test may extend via test.functional.ui.screen.Opts.config
  ---@type nvim_tree.config
  default_config = {
    renderer = {
      root_folder_label = ":t", -- ensure that a consistently named root directory is shown
    },
    git = {
      enable = false, -- avoid spawning git for every test, enable explicitly for git tests
    },
  },
}

---Return the value of an environment variable, asserting presence
---return @string
function M.env(name)
  local val = os.getenv(name)
  assert(val, "$" .. name .. " not set")
  return val
end

---Execute vim.system and blocks until completion
---If vim.system is not available, use n.fn.system
---Assers RC=0 only for nvim > 0.12
---@param cmd string[] Command to execute
function M.sys(cmd)
  if vim.system then
    local out = vim.system(cmd):wait()
    assert(out.code == 0, vim.inspect(out))
  else
    -- vim.system and n.system are not available for neovim 0.12 func tests
    -- this will fail silently
    require("test.functional.testnvim")().fn.system(cmd)
  end
end

---Create /tmp/nvt_func or populated /tmp/nvt_func/data
---@param dir_data? string relative path of data directory to copy for test instance cwd
---@return string absolute path
function M.setup_cwd(dir_data)
  local cwd = M.root

  -- always blow away and recreate the cwd of the test instance
  M.sys({ "rm", "-rf", cwd })
  M.sys({ "mkdir", "-p", cwd })

  -- if data is present, recursively copy it and use that as cwd
  if dir_data then
    local stat, err = vim.uv.fs_stat(dir_data)
    assert(not err,                           err)
    assert(stat and stat.type == "directory", dir_data .. " not a directory")

    cwd = cwd .. "/data"
    M.sys({ "cp", "-p", "-R", dir_data, cwd })
  end

  return cwd
end

local root_pattern = vim.pesc(root)
local root_expected_repl = root_expected:gsub("%%", "%%%%")

---Reverse of fixtures resolve: replace root with root_expected
---@param str string
---@return string
function M.unresolve(str)
  if root == root_expected then
    return str
  end
  return (str:gsub(root_pattern, root_expected_repl))
end

---Reverse of fixtures resolve_grid: the padding following each path is extended to keep the line width
---@param grid string
---@return string
function M.unresolve_grid(grid)
  if root == root_expected then
    return grid
  end
  local pad = string.rep(" ", M.root_delta)
  return (grid:gsub(root_pattern .. "(%S*)", function(rest)
    return root_expected .. rest .. pad
  end))
end

---Return the contents of a file, assert fail on any error
---@param path string absolute
---@return any
function M.read_file(path)
  local file, errmsg = io.open(path, "r")
  assert(file and not errmsg, errmsg)

  local content = file:read("*all")

  file:close()

  return content
end

---Write to a file, assert fail on any error
---@param path string absolute
---@param content? any
function M.write_file(path, content)
  local file, errmsg = io.open(path, "w")
  assert(file and not errmsg, errmsg)

  file:write(content)

  file:close()
end

return M
