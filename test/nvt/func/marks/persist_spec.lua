local n = require("test.functional.testnvim")()
local nf = require("test.nvt.func.fixtures")
local t = nf.require_testutil()
local nu = require("test.nvt.func.util")

--- @type test.functional.ui.screen
local screen

local marks_json = nf.resolve("/tmp/nvt_func/data/marks.json")

t.before_each(function()
  screen = nf.create_session({
    data = "test/nvt/func/marks/persist_data",
    screen_opts = {
      ext_messages = true,
      ext_linegrid = true,
    },
    config = {
      bookmarks = {
        persist = marks_json,
      },
    },
  })
end)


t.describe("marks persist", function()
  t.it("load", function()
    -- create some saved marks
    local marks = {
      nf.resolve("/tmp/nvt_func/data/f1"),
      nf.resolve("/tmp/nvt_func/data/d1"),
      nf.resolve("/tmp/nvt_func/data/d1/d1f2"),
    }
    nu.write_file(marks_json, vim.json.encode(marks))

    nf.feed_sync({
      ":NvimTreeOpen<CR>",
      "E",
    })

    screen:expect({
      attr_ids = {},
      grid = [[
  ^data                        │                                                 |
󰆤   d1                      │~                                                |
       d1f1                  │~                                                |
󰆤      d1f2                  │~                                                |
󰆤    f1                      │~                                                |
     marks.json              │~                                                |
~                             │~                                                |*17
NvimTree_1 [-]                 [No Name]                                        |
]],
    })
  end)


  t.it("save", function()
    -- synchronously save some new marks
    nf.feed_sync({
      ":NvimTreeOpen<CR>",
      "E",
      "<down><down>",
      "m",
      "<down><down>",
      "m",
    })

    screen:expect({
      attr_ids = {},
      grid = [[
  data                        │                                                 |
    d1                      │~                                                |
󰆤      d1f1                  │~                                                |
       d1f2                  │~                                                |
󰆤 ^   f1                      │~                                                |
     marks.json              │~                                                |
~                             │~                                                |*17
NvimTree_1 [-]                 [No Name]                                        |
]],
    })

    -- persisted as expected
    local actual = vim.json.decode(nu.read_file(marks_json))
    table.sort(actual)

    local expected = {
      nf.resolve("/tmp/nvt_func/data/d1/d1f1"),
      nf.resolve("/tmp/nvt_func/data/f1"),
    }
    t.eq(expected, actual)

    -- remove and add a mark
    nf.feed_sync({
      "G",
      "<up>",
      "m",
      "<up>",
      "m",
    })

    screen:expect({
      attr_ids = {},
      grid = [[
  data                        │                                                 |
    d1                      │~                                                |
󰆤      d1f1                  │~                                                |
󰆤   ^   d1f2                  │~                                                |
     f1                      │~                                                |
     marks.json              │~                                                |
~                             │~                                                |*17
NvimTree_1 [-]                 [No Name]                                        |
]],
    })

    -- no clobbering of d1f1
    actual = vim.json.decode(nu.read_file(marks_json))
    table.sort(actual)

    expected = {
      nf.resolve("/tmp/nvt_func/data/d1/d1f1"),
      nf.resolve("/tmp/nvt_func/data/d1/d1f2"),
    }
    t.eq(expected, actual)
  end)

  t.it("save fail bad path", function()
    -- bad path
    nf.nvt_setup({
      bookmarks = {
        persist = "/foo/bar/baz",
      }
    })

    nf.feed_sync({
      ":NvimTreeOpen<CR>",
      "<down>",
      "m",
    })

    screen:expect({
      messages = {
        { content = { { "[NvimTree] Invalid bookmarks.persist, disabling persistence: /foo/bar/baz: No such file or directory", "WarningMsg" } }, history = true, kind = "echomsg", },
      },
      attr_ids = {},
      grid = [[
  data                        │                                                 |
󰆤 ^  d1                      │~                                                |
     f1                      │~                                                |
~                             │~                                                |*20
NvimTree_1 [-]                 [No Name]                                        |
]],
    })

    -- persistence should be disabled
    local config = n.exec_lua(function()
      return require("nvim-tree.api").config.global()
    end)
    t.eq(config.bookmarks.persist, false, "config.bookmarks.persist was not disabled")
  end)

  t.pending("load fail bad path", function()
    -- nop
    --   or
    -- notify.warn(string.format("Failed to load bookmarks: %s", loaded_marks))
  end)

  t.pending("load fail bad data", function()
    -- notify.warn(string.format("Failed to load bookmarks: %s", loaded_marks))
  end)
end)

-- vim:colorcolumn=80
