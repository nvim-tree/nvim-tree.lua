-- compatibility shims
if vim.fn.has("nvim-0.13") == 0 then
  require("test.nvt.compat.012")
end

-- add nvim-tree to &runtimepath, for use by test runner
vim.opt.runtimepath:prepend(vim.fn.getcwd())

-- normal preload helper as per :help dev-test-plugin
require("test.functional.preload")
