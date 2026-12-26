-- 0.12 compatibility hacks
-- these are fragile, however we don't expect 0.12 to change
print("adding 0.12 compatibility hacks\n")

-- inject shim for missing test.cmakeconfig.paths
package.path = package.path .. ";" .. vim.fn.getcwd() .. "/test/nvt/compat/012/?.lua;"

local n = require("test.functional.testnvim")()
local compat_util = require("test.nvt.compat.compat_util")

-- replace hardcoded relative path with absolute VIMRUNTIME, see testnvim.lua 0.13+
compat_util.replace_nvim_argv(
  n.nvim_argv,
  "lua dofile(\"runtime/colors/vim.lua\")",
  ("lua dofile(%q)"):format(vim.fs.joinpath(vim.uv.os_getenv("VIMRUNTIME"), "colors/vim.lua"))
)
