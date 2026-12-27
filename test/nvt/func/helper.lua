-- vim.fn does not exist under busted runner
local nvim_011 = os.getenv("NVIM_011")

-- compatibility shims
if nvim_011 then
  require("test.nvt.compat.011")
  require("test.nvt.compat.012")
elseif vim.fn.has("nvim-0.13") == 0 then
  require("test.nvt.compat.012")
end

-- add nvim-tree to &runtimepath, for use by test runner, 011 has it on package.path
if not nvim_011 then
  vim.opt.runtimepath:prepend(vim.fn.getcwd())
end

-- normal preload helper as per :help dev-test-plugin
require("test.functional.preload")
