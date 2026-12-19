-- 0.12 compatibility hacks
-- these are fragile, however we don't expect 0.12 to change

-- inject shim for missing test.cmakeconfig.paths
package.path = package.path .. ";" .. vim.fn.getcwd() .. "/test/nvt/compat/012/?.lua;"

-- replace hardcoded relative path with absolute VIMRUNTIME, see testnvim.lua 0.13+
-- calling n.clear with args_rm isn't viable as it will change the order and doesn't seem to be able to remove a single --cmd
local n = require("test.functional.testnvim")()
local cmd_from = 'lua dofile("runtime/colors/vim.lua")'
local cmd_to = ("lua dofile(%q)"):format(vim.fs.joinpath(vim.env.VIMRUNTIME, "colors/vim.lua"))
local replaced = false
for i, arg in ipairs(n.nvim_argv) do
  if arg == cmd_from then
    n.nvim_argv[i] = cmd_to
    replaced = true
    break
  end
end
assert(replaced, string.format("\n0.12 compat:\nn.nvim_argv --cmd: could not find \n'%s'\n to replace with \n'%s'\n", cmd_from, cmd_to))
