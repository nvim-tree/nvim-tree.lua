local n = require("test.functional.testnvim")()
local nf = require("test.nvt.func.fixtures")
local t = nf.require_testutil()

--- @type test.functional.ui.screen
local screen


t.before_each(function()
  -- don't use ext_messages as the pick window prompt is a print, not a prompt

  screen = nf.create_session({
    data = "test/nvt/func/node/open/horizontal_data",
  })
end)


t.describe("node.open.horizontal", function()
  t.it("one file window", function()
    nf.feed_sync({
      ":e f1<CR>",
      ":NvimTreeOpen<CR>",
      "<down><down>",
      "<C-x>",
    })

    screen:expect({
      attr_ids = {},
      grid = [[
  data                        │^f2                                               |
     f1                      │~                                                |
     f2                      │~                                                |
~                             │~                                                |*8
~                             │f2                                               |
~                             │f1                                               |
~                             │~                                                |*10
NvimTree_1 [-]                 f1                                               |
      ]],
    })
  end)


  t.it("two file windows", function()
    -- the window picker only prints its prompt when cmdheight > 0
    n.command("set cmdheight=1")

    -- user's stl fillchars to temporarily remove
    n.exec_lua(function()
      vim.o.fillchars = "stl:S,stlnc:N,wbr:W"
    end)

    nf.feed_sync({
      ":e f1<CR>",
      "<C-w><C-v>",
      ":NvimTreeOpen<CR>",
      "<down><down>",
      "<C-x>",
    })

    screen:expect({
      grid = [[
{NvimTreeSignColumn:  }{NvimTreeRootFolder:data}{NvimTreeNormal:                        }{NvimTreeWinSeparator:│}f1                      │f1                      |
{NvimTreeSignColumn:  }{NvimTreeFolderArrowClosed:  }{NvimTreeFileIcon:}{NvimTreeNormal: f1                      }{NvimTreeWinSeparator:│}{1:~                       }│{1:~                       }|
{NvimTreeSignColumn:  }{NvimTreeFolderArrowClosedCL:  }{NvimTreeFileIconCL:}{NvimTreeNormalCL: f2                      }{NvimTreeWinSeparator:│}{1:~                       }│{1:~                       }|
{NvimTreeEndOfBuffer:~                             }{NvimTreeWinSeparator:│}{1:~                       }│{1:~                       }|*19
{NvimTreeStatusLine:NvimTree_1 [-]                 }{NvimTreeWindowPicker:           A                        B            }|
Pick window: ^                                                                   |
      ]],
    })

    nf.feed_sync({
      "b",
    })

    -- fillchars back
    screen:expect({
      attr_ids = {},
      grid = [[
  data                        │f1                      │^f2                      |
     f1                      │~                       │~                       |
     f2                      │~                       │~                       |
~                             │~                       │~                       |*8
~                             │~                       │f2 SSSSSSSSSSSSSSSSSSSSS|
~                             │~                       │f1                      |
~                             │~                       │~                       |*9
NvimTree_1 [-] NNNNNNNNNNNNNNNNf1 NNNNNNNNNNNNNNNNNNNNNNf1 NNNNNNNNNNNNNNNNNNNNN|
                                                                                |
]],
    })

    -- fillchars should be identical
    local fillchars = n.exec_lua(function()
      return vim.o.fillchars
    end)
    t.eq("stl:S,stlnc:N,wbr:W", fillchars, "fillchars has not been properly restored")
  end)


  t.it("two file windows window_picker.enable = false", function()
    nf.nvt_setup({
      actions = { open_file = { window_picker = { enable = false } } },
      renderer = {
      },
    })

    nf.feed_sync({
      ":e f1<CR>",
      "<C-w><C-v>",
      ":NvimTreeOpen<CR>",
      "<down><down>",
      "<C-x>",
    })

    screen:expect({
      attr_ids = {},
      grid = [[
  data                        │^f2                      │f1                      |
     f1                      │~                       │~                       |
     f2                      │~                       │~                       |
~                             │~                       │~                       |*8
~                             │f2                      │~                       |
~                             │f1                      │~                       |
~                             │~                       │~                       |*10
NvimTree_1 [-]                 f1                       f1                      |
      ]],
    })
  end)


  t.it("no windows", function()
    nf.feed_sync({
      ":NvimTreeOpen<CR>",
      ":only<CR>",
      "<down><down>",
      "<C-x>",
    })

    screen:expect({
      attr_ids = {},
      grid = [[
  data                        │^f2                                               |
     f1                      │~                                                |
     f2                      │~                                                |
~                             │~                                                |*20
NvimTree_1 [-]                 f2                                               |
      ]],
    })
  end)


  t.it("buffer window exists", function()
    nf.feed_sync({
      ":e f1<CR>",
      "<C-w><C-v>",
      ":e f2<CR>",
      ":NvimTreeOpen<CR>",
      "<down><down>",
      "<C-x>",
    })

    screen:expect({
      attr_ids = {},
      grid = [[
  data                        │^f2                      │f1                      |
     f1                      │~                       │~                       |
     f2                      │~                       │~                       |
~                             │~                       │~                       |*20
NvimTree_1 [-]                 f2                       f1                      |
      ]],
    })
  end)
end)


t.describe("node.open.horizontal_no_picker", function()
  t.it("two file windows", function()
    nf.feed_sync({
      ":e f1<CR>",
      "<C-w><C-v>",
      ":NvimTreeOpen<CR>",
      "<down><down>",
    })

    n.exec_lua(function()
      require("nvim-tree.api").node.open.horizontal_no_picker()
    end)

    screen:expect({
      attr_ids = {},
      grid = [[
  data                        │^f2                      │f1                      |
     f1                      │~                       │~                       |
     f2                      │~                       │~                       |
~                             │~                       │~                       |*8
~                             │f2                      │~                       |
~                             │f1                      │~                       |
~                             │~                       │~                       |*10
NvimTree_1 [-]                 f1                       f1                      |
      ]],
    })
  end)
end)

-- vim:colorcolumn=80
