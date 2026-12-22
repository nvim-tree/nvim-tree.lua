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

  t.it("load ok bad path", function()
    -- bad path
    nf.nvt_setup({
      bookmarks = {
        persist = "/invalid/path",
      }
    })

    nf.feed_sync({
      ":NvimTreeOpen<CR>",
    })

    -- failure to load is not reported
    screen:expect({
      attr_ids = {},
      grid = [[
  ^data                        │                                                 |
    d1                      │~                                                |
     f1                      │~                                                |
~                             │~                                                |*20
NvimTree_1 [-]                 [No Name]                                        |
]],
    })

    -- persistence should not be disabled
    local config = n.exec_lua(function()
      return require("nvim-tree.api").config.global()
    end)
    t.eq(config.bookmarks.persist, "/invalid/path", "config.bookmarks.persist was changed")
  end)

  t.it("save fail bad path", function()
    -- bad path
    nf.nvt_setup({
      bookmarks = {
        persist = "/invalid/path",
      }
    })

    nf.feed_sync({
      ":NvimTreeOpen<CR>",
      "<down>",
      "m",
    })

    screen:expect({
      messages = {
        { content = { { "[NvimTree] Invalid bookmarks.persist, disabling persistence: /invalid/path: No such file or directory", "WarningMsg" } }, history = true, kind = "echomsg", },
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

  t.it("load fail bad data", function()
    local bad_json = "[bad json("

    -- create a bad marks file
    nu.write_file(marks_json, bad_json)

    nf.feed_sync({
      ":NvimTreeOpen<CR>",
    })

    -- error is reported
    screen:expect({
      messages = {
        { content = { { nf.resolve("[NvimTree] Failed to load bookmarks from /tmp/nvt_func/data/marks.json: Expected value but found invalid token at character 2"), "WarningMsg" } }, history = true, kind = "echomsg", },
      },
      attr_ids = {},
      grid = [[
  ^data                        │                                                 |
    d1                      │~                                                |
     f1                      │~                                                |
     marks.json              │~                                                |
~                             │~                                                |*19
NvimTree_1 [-]                 [No Name]                                        |
]],
    })

    t.eq(bad_json, nu.read_file(marks_json), "bad marks file changed")

    -- create a mark
    nf.feed_sync({
      ":NvimTreeOpen<CR>",
      "<down>",
      "m",
    })

    screen:expect({
      messages = {
      },
      attr_ids = {},
      grid = [[
  data                        │                                                 |
󰆤 ^  d1                      │~                                                |
     f1                      │~                                                |
     marks.json              │~                                                |
~                             │~                                                |*19
NvimTree_1 [-]                 [No Name]                                        |
]],
    })

    -- file is overwritten with good data
    local actual = vim.json.decode(nu.read_file(marks_json))
    local expected = {
      nf.resolve("/tmp/nvt_func/data/d1"),
    }
    t.eq(expected, actual, "marks file not overwritten")
  end)
end)

-- vim:colorcolumn=80
