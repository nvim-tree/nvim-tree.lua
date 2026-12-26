local M = {}

---Exactly replaces an argument in n.nvim_argv
---asserts replacement was done
-- calling n.clear with args_rm isn't viable as it will change the order and doesn't seem to be able to remove a single --cmd
---@param nvim_argv string[] from n.nvim_argv
---@param from string
---@param to string
function M.replace_nvim_argv(nvim_argv, from, to)
  local replaced = false
  for i, arg in ipairs(nvim_argv) do
    if arg == from then
      nvim_argv[i] = to
      replaced = true
      break
    end
  end
  assert(replaced, string.format("\ncompatibility hacks:\nn.nvim_argv: could not find \n'%s'\n to replace with \n'%s'\n", from, to))
end

return M
