local n = require("test.functional.testnvim")()
local nf = require("test.nvt.func.fixtures")
local t = nf.require_testutil()

--- @type test.functional.ui.screen
local screen


t.before_each(function()
  screen = nf.create_session({
    data = "test/nvt/func/marks/toggle_data",
  })

  -- git doesn't track empty directories
  -- TODO 0.11 functest shim in missing vim.fn.mkdir, vim.fn.has etc. - maybe -ll
  n.fn.mkdir(nf.resolve("/tmp/nvt_func/data/d3"))
end)


t.describe("marks.toggle", function()
  t.it("singles", function()
    -- mark a variety
    nf.feed_sync({
      ":NvimTreeOpen<CR>",
      "<down>",
      "m",
      "<CR>",
      "<down>",
      "m",
      "<down><down>",
      "m",
      "G",
      "m",
    })

    screen:expect({
      attr_ids = {},
      grid = [[
  data                        │                                                 |
󰆤   d1                      │~                                                |
󰆤      d1f1                  │~                                                |
       d1f2                  │~                                                |
󰆤   d2                      │~                                                |
    d3                      │~                                                |
     f1                      │~                                                |
󰆤   ^ f2                      │~                                                |
~                             │~                                                |*15
NvimTree_1 [-]                 [No Name]                                        |
]],
    })


    -- unmark some and close one folder with marks
    nf.feed_sync({
      "G",
      "m",
      "<up><up><up>",
      "m",
      "<up><up><up>",
      "<CR>",
      "m",
    })

    screen:expect({
      attr_ids = {},
      grid = [[
  data                        │                                                 |
   ^ d1                      │~                                                |
    d2                      │~                                                |
    d3                      │~                                                |
     f1                      │~                                                |
     f2                      │~                                                |
~                             │~                                                |*17
NvimTree_1 [-]                 [No Name]                                        |
]],
    })


    -- open and check file is still marked
    nf.feed_sync({
      "gg",
      "E",
    })

    screen:expect({
      attr_ids = {},
      grid = [[
  ^data                        │                                                 |
    d1                      │~                                                |
󰆤      d1f1                  │~                                                |
       d1f2                  │~                                                |
    d2                      │~                                                |
       d2f1                  │~                                                |
    d3                      │~                                                |
     f1                      │~                                                |
     f2                      │~                                                |
~                             │~                                                |*14
NvimTree_1 [-]                 [No Name]                                        |
]],
    })
  end)


  t.it("multiples", function()
    -- mark a variety
    nf.feed_sync({
      ":NvimTreeOpen<CR>",
      "E",
      "<down><down><down>",
      "<S-v>",
      "<down><down><down><down>",
      "m",
    })

    screen:expect({
      attr_ids = {},
      grid = [[
  data                        │                                                 |
    d1                      │~                                                |
       d1f1                  │~                                                |
󰆤      d1f2                  │~                                                |
󰆤   d2                      │~                                                |
󰆤      d2f1                  │~                                                |
󰆤   d3                      │~                                                |
󰆤 ^   f1                      │~                                                |
     f2                      │~                                                |
~                             │~                                                |*14
NvimTree_1 [-]                 [No Name]                                        |
]],
    })

    -- toggle all, including root
    nf.feed_sync({
      "gg",
      "<S-v>",
      "G",
      "m",
    })

    screen:expect({
      attr_ids = {},
      grid = [[
  data                        │                                                 |
󰆤   d1                      │~                                                |
󰆤      d1f1                  │~                                                |
       d1f2                  │~                                                |
    d2                      │~                                                |
       d2f1                  │~                                                |
    d3                      │~                                                |
     f1                      │~                                                |
󰆤   ^ f2                      │~                                                |
~                             │~                                                |*14
NvimTree_1 [-]                 [No Name]                                        |
]],
    })
  end)
end)

-- vim:colorcolumn=80
