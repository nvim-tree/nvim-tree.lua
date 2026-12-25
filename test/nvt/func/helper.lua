-- compatibility shims
if not vim.fn then -- implies 0.11
  --inject nvim-tree into test runner via package path instead of runtime path
  package.path = vim.uv.cwd() .. "/lua/?.lua;" .. package.path
  package.path = vim.uv.cwd() .. "/lua/?/init.lua;" .. package.path
  require("test.nvt.compat.011")
elseif vim.fn.has("nvim-0.13") == 0 then
  require("test.nvt.compat.012")
end

-- add nvim-tree to &runtimepath, for use by test runner
if vim.opt then -- implies > 0.11
  vim.opt.runtimepath:prepend(vim.fn.getcwd())
end

-- normal preload helper as per :help dev-test-plugin
require("test.functional.preload")
