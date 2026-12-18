-- compatibility shims
if vim.fn.has("nvim-0.13") == 0 then
  require("test.nvt.compat.012")
end

-- normal preload helper as per :help dev-test-plugin
require("test.functional.preload")
