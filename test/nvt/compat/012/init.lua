-- 0.12 compatibility hacks
-- these are fragile, however we don't expect 0.12 to change

-- inject shim for missing test.cmakeconfig.paths
package.path = package.path .. ";" .. vim.fn.getcwd() .. "/test/nvt/compat/012/?.lua;"

-- replace hardcoded &rtp under cwd with VIMRUNTIME, see testnvim.lua 0.13+
-- calling n.clear with args_rm isn't viable as it will change the order and doesn't seem to be able to remove a single --cmd
local n = require("test.functional.testnvim")()
for i, arg in ipairs(n.nvim_argv) do
  if arg == 'lua dofile("runtime/colors/vim.lua")' then
    n.nvim_argv[i] = ("lua ofile(%q)"):format(vim.fs.joinpath(vim.env.VIMRUNTIME, "colors/vim.lua"))
  end
end
