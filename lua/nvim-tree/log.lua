local config = require("nvim-tree.config")

---@alias LogTypes "all" | "config" | "copy_paste" | "dev" | "diagnostics" | "git" | "profile" | "watcher"

---@type table<LogTypes, boolean>
local types = {}

---@type string
local file_path

local M = {}

--- Write to log file
---@param typ string as per log.types config
---@param fmt string for string.format
---@param ... any arguments for string.format
function M.raw(typ, fmt, ...)
  if not M.enabled(typ) then
    return
  end

  local line = string.format(fmt, ...)
  local file = io.open(file_path, "a")
  if file then
    io.output(file)
    io.write(line)
    io.close(file)
  end
end

--- Write to a new file
---@param typ LogTypes as per log.types config
---@param path string absolute path
---@param fmt string for string.format
---@param ... any arguments for string.format
function M.file(typ, path, fmt, ...)
  if not M.enabled(typ) then
    return
  end

  local line = string.format(fmt, ...)
  local file = io.open(path, "w")
  if file then
    io.output(file)
    io.write(line)
    io.close(file)
  end
end

---@class Profile
---@field start number nanos
---@field tag string

--- Write profile start to log file
--- START is prefixed
---@param fmt string for string.format
---@param ... any arguments for string.format
---@return Profile to pass to profile_end
function M.profile_start(fmt, ...)
  local profile = {}
  if M.enabled("profile") then
    profile.start = vim.uv.hrtime()
    profile.tag = string.format((fmt or "???"), ...)
    M.line("profile", "START %s", profile.tag)
  end
  return profile
end

--- Write profile end to log file
--- END is prefixed and duration in seconds is suffixed
---@param profile Profile returned from profile_start
function M.profile_end(profile)
  if M.enabled("profile") and type(profile) == "table" then
    local millis = profile.start and math.modf((vim.uv.hrtime() - profile.start) / 1000000) or -1
    M.line("profile", "END   %s %dms", profile.tag or "", millis)
  end
end

--- Write to log file
--- time and typ are prefixed and a trailing newline is added
---@param typ LogTypes as per log.types config
---@param fmt string for string.format
---@param ... any arguments for string.format
function M.line(typ, fmt, ...)
  if M.enabled(typ) then
    local time = vim.uv.clock_gettime("realtime")
    M.raw(typ,
      string.format(
        "[%s.%03d] [%s] %s\n",
        os.date("%Y-%m-%d %H.%M.%S", time and time.sec),
        time and time.nsec / 1000000 or 0,
        typ,
        (fmt or "???")),
      ...)
  end
end

--- Write to log file with stack appended after newline
--- Use :cfile or :lfile on the log to enable qf/loc navigation
---@param typ LogTypes as per log.types config
---@param fmt string for string.format
---@param ... any arguments for string.format
function M.stack(typ, fmt, ...)
  if M.enabled(typ) then
    local stack = ""
    local level = 2 -- exclude getinfo and this stack function
    local info = debug.getinfo(level)
    while info do
      -- maybe get params
      local params = ""
      for pos = 1, info.nparams, 1 do
        local name, val = debug.getlocal(level, pos)
        params = string.format("%s%s%s=%s", params, (pos == 1 and "" or ", "), tostring(name), tostring(val))
      end

      -- tidy source and attempt to normalise to a relative path
      -- this could be done via vim.pack however that is still a work in progress, notably functests still use :packadd
      local source = info.source:gsub("^@", ""):gsub(".*(lua/nvim%-tree/.*)", "%1")

      -- render stack,
      stack = string.format("%s%s:%d: %s %s\n", stack, source, info.currentline, info.name or "", params)
      level = level + 1
      info = debug.getinfo(level)
    end

    M.line(typ, fmt, ...)
    M.raw(typ, "%s", stack)
  end
end

--- Logging is enabled for typ or all
---@param typ LogTypes as per log.types config
---@return boolean
function M.enabled(typ)
  return file_path ~= nil and (types[typ] or types.all)
end

--- Create the log file and enable logging, if globally configured
function M.start()
  if config.g.log and config.g.log.enable and config.g.log.types then
    types = config.g.log.types
    if os.getenv("NVIM_TEST") ~= "1" then
      file_path = string.format("%s/nvim-tree.log", vim.fn.stdpath("log"))
    else
      if _G._nvim_test_id then
        file_path = "/tmp/nvt_test." .. _G._nvim_test_id .. ".log"
      else
        file_path = "/tmp/nvt_test.log"
      end
    end
    if config.g.log.truncate then
      os.remove(file_path)
    end
    if config.g.notify.threshold <= vim.log.levels.DEBUG then
      require("nvim-tree.notify").debug("nvim-tree.lua logging to " .. file_path)
    end
  end
end

return M
