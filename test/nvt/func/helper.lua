-- compatibility shims
if not vim.fn then -- implies 0.11
  require("test.nvt.compat.011")
  require("test.nvt.compat.012")
elseif vim.fn.has("nvim-0.13") == 0 then -- 0.12
  require("test.nvt.compat.012")
end

-- add nvim-tree to &runtimepath, for use by test runner
if vim.opt then -- implies > 0.11, which adds them to package.path
  vim.opt.runtimepath:prepend(vim.fn.getcwd())
end

-- normal preload helper as per :help dev-test-plugin
require("test.functional.preload")
