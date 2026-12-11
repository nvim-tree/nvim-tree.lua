local t = require("test.testutil")
local n = require("test.functional.testnvim")()
local nf = require("test.nvt.func.fixtures")

-- 0.12 global compatibility
---@diagnostic disable-next-line: inject-field, undefined-global
t.describe, t.it, t.before_each = t.describe or describe, t.it or it, t.before_each or before_each


--- @type test.functional.ui.screen
local screen


t.before_each(function()
  screen = nf.create_session({
    data = "test/nvt/func/fs/cut_data",
    screen_opts = {
      ext_cmdline = true,
      ext_messages = true,
      ext_linegrid = true,
    },
  })
end)


t.describe("fs.cut", function()
  t.it("single file", function()
    n.fn.setreg("1", "foo")
    n.fn.setreg("+", "foo")

    nf.feed_sync({
      ":NvimTreeOpen<CR>",
      "<down><down><down>",
      "x",
    })

    t.eq("foo",                               n.fn.getreg("1"))
    t.eq(nf.resolve("/tmp/nvt_func/data/f1"), n.fn.getreg("+"))

    screen:expect({
      grid = [[
  {NvimTreeSignColumn:  }{NvimTreeRootFolder:data}{NvimTreeNormal:                        }{NvimTreeWinSeparator:│}                                                 |
  {NvimTreeSignColumn:  }{NvimTreeFolderArrowClosed: }{NvimTreeClosedFolderIcon:}{NvimTreeNormal: }{NvimTreeFolderName:d1}{NvimTreeNormal:                      }{NvimTreeWinSeparator:│}{1:~                                                }|
  {NvimTreeSignColumn:  }{NvimTreeFolderArrowClosed: }{NvimTreeClosedFolderIcon:}{NvimTreeNormal: }{NvimTreeFolderName:d2}{NvimTreeNormal:                      }{NvimTreeWinSeparator:│}{1:~                                                }|
  {NvimTreeSignColumn:  }{NvimTreeFolderArrowClosedCL:^  }{NvimTreeFileIconCL:}{NvimTreeNormalCL: }{NvimTreeCutHLCL:f1}{NvimTreeNormalCL:                      }{NvimTreeWinSeparator:│}{1:~                                                }|
  {NvimTreeSignColumn:  }{NvimTreeFolderArrowClosed:  }{NvimTreeFileIcon:}{NvimTreeNormal: f2                      }{NvimTreeWinSeparator:│}{1:~                                                }|
  {NvimTreeEndOfBuffer:~                             }{NvimTreeWinSeparator:│}{1:~                                                }|*18
  {NvimTreeStatusLine:NvimTree_1 [-]                 }{2:[No Name]                                        }|
    ]],
      messages = { { content = { { nf.resolve("[NvimTree] /tmp/nvt_func/data/f1 cut to clipboard.") } }, history = true, kind = "echomsg" } },
    })
  end)


  t.it("api single file", function()
    n.fn.setreg("1", "foo")
    n.fn.setreg("+", "foo")

    nf.feed_sync({
      ":NvimTreeOpen<CR>",
      "<down><down><down>",
    })

    n.exec_lua(function()
      require("nvim-tree.api").fs.cut()
    end)

    t.eq("foo",                               n.fn.getreg("1"))
    t.eq(nf.resolve("/tmp/nvt_func/data/f1"), n.fn.getreg("+"))

    screen:expect({
      grid = [[
  {NvimTreeSignColumn:  }{NvimTreeRootFolder:data}{NvimTreeNormal:                        }{NvimTreeWinSeparator:│}                                                 |
  {NvimTreeSignColumn:  }{NvimTreeFolderArrowClosed: }{NvimTreeClosedFolderIcon:}{NvimTreeNormal: }{NvimTreeFolderName:d1}{NvimTreeNormal:                      }{NvimTreeWinSeparator:│}{1:~                                                }|
  {NvimTreeSignColumn:  }{NvimTreeFolderArrowClosed: }{NvimTreeClosedFolderIcon:}{NvimTreeNormal: }{NvimTreeFolderName:d2}{NvimTreeNormal:                      }{NvimTreeWinSeparator:│}{1:~                                                }|
  {NvimTreeSignColumn:  }{NvimTreeFolderArrowClosedCL:^  }{NvimTreeFileIconCL:}{NvimTreeNormalCL: }{NvimTreeCutHLCL:f1}{NvimTreeNormalCL:                      }{NvimTreeWinSeparator:│}{1:~                                                }|
  {NvimTreeSignColumn:  }{NvimTreeFolderArrowClosed:  }{NvimTreeFileIcon:}{NvimTreeNormal: f2                      }{NvimTreeWinSeparator:│}{1:~                                                }|
  {NvimTreeEndOfBuffer:~                             }{NvimTreeWinSeparator:│}{1:~                                                }|*18
  {NvimTreeStatusLine:NvimTree_1 [-]                 }{2:[No Name]                                        }|
    ]],
      messages = { { content = { { nf.resolve("[NvimTree] /tmp/nvt_func/data/f1 cut to clipboard.") } }, history = true, kind = "echomsg" } },
    })
  end)


  t.it("single dir", function()
    n.fn.setreg("+", "foo")

    nf.feed_sync({
      ":NvimTreeOpen<CR>",
      "<down><down>",
      "x",
    })

    t.eq(nf.resolve("/tmp/nvt_func/data/d2/"), n.fn.getreg("+"))

    screen:expect({
      grid = [[
  {NvimTreeSignColumn:  }{NvimTreeRootFolder:data}{NvimTreeNormal:                        }{NvimTreeWinSeparator:│}                                                 |
  {NvimTreeSignColumn:  }{NvimTreeFolderArrowClosed: }{NvimTreeClosedFolderIcon:}{NvimTreeNormal: }{NvimTreeFolderName:d1}{NvimTreeNormal:                      }{NvimTreeWinSeparator:│}{1:~                                                }|
  {NvimTreeSignColumn:  }{NvimTreeFolderArrowClosedCL:^ }{NvimTreeClosedFolderIconCL:}{NvimTreeNormalCL: }{NvimTreeCutHLCL:d2}{NvimTreeNormalCL:                      }{NvimTreeWinSeparator:│}{1:~                                                }|
  {NvimTreeSignColumn:  }{NvimTreeFolderArrowClosed:  }{NvimTreeFileIcon:}{NvimTreeNormal: f1                      }{NvimTreeWinSeparator:│}{1:~                                                }|
  {NvimTreeSignColumn:  }{NvimTreeFolderArrowClosed:  }{NvimTreeFileIcon:}{NvimTreeNormal: f2                      }{NvimTreeWinSeparator:│}{1:~                                                }|
  {NvimTreeEndOfBuffer:~                             }{NvimTreeWinSeparator:│}{1:~                                                }|*18
  {NvimTreeStatusLine:NvimTree_1 [-]                 }{2:[No Name]                                        }|
    ]],
      messages = { { content = { { nf.resolve("[NvimTree] /tmp/nvt_func/data/d2 cut to clipboard.") } }, history = true, kind = "echomsg" } },
    })
  end)

  t.it("toggle one", function()
    n.fn.setreg("+", "foo")

    nf.feed_sync({
      ":NvimTreeOpen<CR>",
      "<down><down><down>",
      "x",
    })

    t.eq(nf.resolve("/tmp/nvt_func/data/f1"), n.fn.getreg("+"))

    screen:expect({
      attr_ids = {},
      grid = [[
  data                        │                                                 |
    d1                      │~                                                |
    d2                      │~                                                |
  ^   f1                      │~                                                |
     f2                      │~                                                |
~                             │~                                                |*18
NvimTree_1 [-]                 [No Name]                                        |
    ]],
      messages = { { content = { { nf.resolve("[NvimTree] /tmp/nvt_func/data/f1 cut to clipboard.") } }, history = true, kind = "echomsg" } },
    })

    nf.feed_sync({
      "x",
    })

    t.eq("", n.fn.getreg("+"))

    screen:expect({
      attr_ids = {},
      grid = [[
  data                        │                                                 |
    d1                      │~                                                |
    d2                      │~                                                |
  ^   f1                      │~                                                |
     f2                      │~                                                |
~                             │~                                                |*18
NvimTree_1 [-]                 [No Name]                                        |
    ]],
      messages = { { content = { { nf.resolve("[NvimTree] /tmp/nvt_func/data/f1 removed from clipboard.") } }, history = true, kind = "echomsg" } },
    })
  end)


  t.it("toggle many", function()
    n.fn.setreg("+", "foo")

    nf.feed_sync({
      ":NvimTreeOpen<CR>",
      "<Down>",
      "x",
    })

    t.eq(nf.resolve("/tmp/nvt_func/data/d1/"), n.fn.getreg("+"))

    screen:expect({
      attr_ids = {},
      grid = [[
  data                        │                                                 |
  ^  d1                      │~                                                |
    d2                      │~                                                |
     f1                      │~                                                |
     f2                      │~                                                |
~                             │~                                                |*18
NvimTree_1 [-]                 [No Name]                                        |
    ]],
      messages = { { content = { { nf.resolve("[NvimTree] /tmp/nvt_func/data/d1 cut to clipboard.") } }, history = true, kind = "echomsg" } },
    })

    nf.feed_sync({
      "<S-v>",
      "<Down>",
      "x",
    })

    t.eq(nf.resolve("/tmp/nvt_func/data/d2/"), n.fn.getreg("+"))

    screen:expect({
      attr_ids = {},
      grid = [[
  data                        │                                                 |
    d1                      │~                                                |
  ^  d2                      │~                                                |
     f1                      │~                                                |
     f2                      │~                                                |
~                             │~                                                |*18
NvimTree_1 [-]                 [No Name]                                        |
    ]],
      messages = { { content = { { "[NvimTree] 1 nodes cut to clipboard." } }, history = true, kind = "echomsg" } },
    })
  end)


  t.it("no system clipboard", function()
    nf.nvt_setup({
      actions = {
        use_system_clipboard = false,
      },
    })

    n.fn.setreg("1", "foo")
    n.fn.setreg("+", "foo")
    --
    nf.feed_sync({
      ":NvimTreeOpen<CR>",
      "<down><down><down>",
      "x",
    })

    t.eq(nf.resolve("/tmp/nvt_func/data/f1"), n.fn.getreg("1"))
    t.eq("foo",                               n.fn.getreg("+"))

    screen:expect({
      attr_ids = {},
      grid = [[
  data                        │                                                 |
    d1                      │~                                                |
    d2                      │~                                                |
  ^   f1                      │~                                                |
     f2                      │~                                                |
~                             │~                                                |*18
NvimTree_1 [-]                 [No Name]                                        |
        ]],
      messages = { { content = { { nf.resolve("[NvimTree] /tmp/nvt_func/data/f1 cut to clipboard.") } }, history = true, kind = "echomsg" } },
    })
  end)


  t.it("single overrides copy", function()
    n.fn.setreg("1", "foo")
    n.fn.setreg("+", "foo")

    nf.feed_sync({
      ":NvimTreeOpen<CR>",
      "<down><down><down>",
      "c",
    })

    t.eq("foo",                               n.fn.getreg("1"))
    t.eq(nf.resolve("/tmp/nvt_func/data/f1"), n.fn.getreg("+"))

    screen:expect({
      grid = [[
  {NvimTreeSignColumn:  }{NvimTreeRootFolder:data}{NvimTreeNormal:                        }{NvimTreeWinSeparator:│}                                                 |
  {NvimTreeSignColumn:  }{NvimTreeFolderArrowClosed: }{NvimTreeClosedFolderIcon:}{NvimTreeNormal: }{NvimTreeFolderName:d1}{NvimTreeNormal:                      }{NvimTreeWinSeparator:│}{1:~                                                }|
  {NvimTreeSignColumn:  }{NvimTreeFolderArrowClosed: }{NvimTreeClosedFolderIcon:}{NvimTreeNormal: }{NvimTreeFolderName:d2}{NvimTreeNormal:                      }{NvimTreeWinSeparator:│}{1:~                                                }|
  {NvimTreeSignColumn:  }{NvimTreeFolderArrowClosedCL:^  }{NvimTreeFileIconCL:}{NvimTreeNormalCL: }{NvimTreeCopiedHLCL:f1}{NvimTreeNormalCL:                      }{NvimTreeWinSeparator:│}{1:~                                                }|
  {NvimTreeSignColumn:  }{NvimTreeFolderArrowClosed:  }{NvimTreeFileIcon:}{NvimTreeNormal: f2                      }{NvimTreeWinSeparator:│}{1:~                                                }|
  {NvimTreeEndOfBuffer:~                             }{NvimTreeWinSeparator:│}{1:~                                                }|*18
  {NvimTreeStatusLine:NvimTree_1 [-]                 }{2:[No Name]                                        }|
    ]],
      messages = { { content = { { nf.resolve("[NvimTree] /tmp/nvt_func/data/f1 copied to clipboard.") } }, history = true, kind = "echomsg" } },
    })

    nf.feed_sync({
      "x",
    })

    screen:expect({
      grid = [[
  {NvimTreeSignColumn:  }{NvimTreeRootFolder:data}{NvimTreeNormal:                        }{NvimTreeWinSeparator:│}                                                 |
  {NvimTreeSignColumn:  }{NvimTreeFolderArrowClosed: }{NvimTreeClosedFolderIcon:}{NvimTreeNormal: }{NvimTreeFolderName:d1}{NvimTreeNormal:                      }{NvimTreeWinSeparator:│}{1:~                                                }|
  {NvimTreeSignColumn:  }{NvimTreeFolderArrowClosed: }{NvimTreeClosedFolderIcon:}{NvimTreeNormal: }{NvimTreeFolderName:d2}{NvimTreeNormal:                      }{NvimTreeWinSeparator:│}{1:~                                                }|
  {NvimTreeSignColumn:  }{NvimTreeFolderArrowClosedCL:^  }{NvimTreeFileIconCL:}{NvimTreeNormalCL: }{NvimTreeCutHLCL:f1}{NvimTreeNormalCL:                      }{NvimTreeWinSeparator:│}{1:~                                                }|
  {NvimTreeSignColumn:  }{NvimTreeFolderArrowClosed:  }{NvimTreeFileIcon:}{NvimTreeNormal: f2                      }{NvimTreeWinSeparator:│}{1:~                                                }|
  {NvimTreeEndOfBuffer:~                             }{NvimTreeWinSeparator:│}{1:~                                                }|*18
  {NvimTreeStatusLine:NvimTree_1 [-]                 }{2:[No Name]                                        }|
    ]],
      messages = { { content = { { nf.resolve("[NvimTree] /tmp/nvt_func/data/f1 cut to clipboard.") } }, history = true, kind = "echomsg" } },
    })
  end)


  t.it("multiple overrides copy", function()
    n.fn.setreg("1", "foo")
    n.fn.setreg("+", "foo")

    nf.feed_sync({
      ":NvimTreeOpen<CR>",
      "<down>",
      "c",
      "<down>",
      "<CR>",
      "<down>",
      "c",
      "<down>",
      "c",
    })

    t.eq("foo", n.fn.getreg("1"))
    t.eq(nf.resolve([[
/tmp/nvt_func/data/d1/
/tmp/nvt_func/data/d2/d2f1
/tmp/nvt_func/data/f1]]), n.fn.getreg("+"))

    screen:expect({
      grid = [[
  {NvimTreeSignColumn:  }{NvimTreeRootFolder:data}{NvimTreeNormal:                        }{NvimTreeWinSeparator:│}                                                 |
  {NvimTreeSignColumn:  }{NvimTreeFolderArrowClosed: }{NvimTreeClosedFolderIcon:}{NvimTreeNormal: }{NvimTreeCopiedHL:d1}{NvimTreeNormal:                      }{NvimTreeWinSeparator:│}{1:~                                                }|
  {NvimTreeSignColumn:  }{NvimTreeFolderArrowOpen: }{NvimTreeOpenedFolderIcon:}{NvimTreeNormal: }{NvimTreeOpenedFolderName:d2}{NvimTreeNormal:                      }{NvimTreeWinSeparator:│}{1:~                                                }|
  {NvimTreeSignColumn:  }{NvimTreeIndentMarker:  }{NvimTreeFolderArrowClosed:  }{NvimTreeFileIcon:}{NvimTreeNormal: }{NvimTreeCopiedHL:d2f1}{NvimTreeNormal:                  }{NvimTreeWinSeparator:│}{1:~                                                }|
  {NvimTreeSignColumn:  }{NvimTreeFolderArrowClosedCL:^  }{NvimTreeFileIconCL:}{NvimTreeNormalCL: }{NvimTreeCopiedHLCL:f1}{NvimTreeNormalCL:                      }{NvimTreeWinSeparator:│}{1:~                                                }|
  {NvimTreeSignColumn:  }{NvimTreeFolderArrowClosed:  }{NvimTreeFileIcon:}{NvimTreeNormal: f2                      }{NvimTreeWinSeparator:│}{1:~                                                }|
  {NvimTreeEndOfBuffer:~                             }{NvimTreeWinSeparator:│}{1:~                                                }|*17
  {NvimTreeStatusLine:NvimTree_1 [-]                 }{2:[No Name]                                        }|
    ]],
      messages = { { content = { { nf.resolve("[NvimTree] /tmp/nvt_func/data/d1 copied to clipboard.") } }, history = true, kind = "echomsg" }, { content = { { nf.resolve("[NvimTree] /tmp/nvt_func/data/d2/d2f1 copied to clipboard.") } }, history = true, kind = "echomsg" }, { content = { { nf.resolve("[NvimTree] /tmp/nvt_func/data/f1 copied to clipboard.") } }, history = true, kind = "echomsg" } },
    })

    nf.feed_sync({
      "gg",
      "<down>",
      "<S-v>",
      "<down><down><down><down>",
      "x",
    })

    screen:expect({
      grid = [[
  {NvimTreeSignColumn:  }{NvimTreeRootFolder:data}{NvimTreeNormal:                        }{NvimTreeWinSeparator:│}                                                 |
  {NvimTreeSignColumn:  }{NvimTreeFolderArrowClosed: }{NvimTreeClosedFolderIcon:}{NvimTreeNormal: }{NvimTreeCutHL:d1}{NvimTreeNormal:                      }{NvimTreeWinSeparator:│}{1:~                                                }|
  {NvimTreeSignColumn:  }{NvimTreeFolderArrowOpen: }{NvimTreeOpenedFolderIcon:}{NvimTreeNormal: }{NvimTreeCutHL:d2}{NvimTreeNormal:                      }{NvimTreeWinSeparator:│}{1:~                                                }|
  {NvimTreeSignColumn:  }{NvimTreeIndentMarker:  }{NvimTreeFolderArrowClosed:  }{NvimTreeFileIcon:}{NvimTreeNormal: }{NvimTreeCopiedHL:d2f1}{NvimTreeNormal:                  }{NvimTreeWinSeparator:│}{1:~                                                }|
  {NvimTreeSignColumn:  }{NvimTreeFolderArrowClosed:  }{NvimTreeFileIcon:}{NvimTreeNormal: }{NvimTreeCutHL:f1}{NvimTreeNormal:                      }{NvimTreeWinSeparator:│}{1:~                                                }|
  {NvimTreeSignColumn:  }{NvimTreeFolderArrowClosedCL:^  }{NvimTreeFileIconCL:}{NvimTreeNormalCL: }{NvimTreeCutHLCL:f2}{NvimTreeNormalCL:                      }{NvimTreeWinSeparator:│}{1:~                                                }|
  {NvimTreeEndOfBuffer:~                             }{NvimTreeWinSeparator:│}{1:~                                                }|*17
  {NvimTreeStatusLine:NvimTree_1 [-]                 }{2:[No Name]                                        }|
    ]],
      messages = { { content = { { "[NvimTree] 4 nodes cut to clipboard." } }, history = true, kind = "echomsg" } },
    })

    t.eq("foo", n.fn.getreg("1"))
    t.eq(nf.resolve([[
/tmp/nvt_func/data/d1/
/tmp/nvt_func/data/d2/
/tmp/nvt_func/data/f1
/tmp/nvt_func/data/f2]]), n.fn.getreg("+"))
  end)


  t.it("dir overrides file", function()
    n.fn.setreg("+", "foo")

    nf.feed_sync({
      ":NvimTreeOpen<CR>",
      "E",
      "<down><down><down>",
      "<S-v>",
      "<down><down><down>",
      "x",
    })

    t.eq(nf.resolve([[
/tmp/nvt_func/data/d1/d1f2
/tmp/nvt_func/data/d2/
/tmp/nvt_func/data/f1]]), n.fn.getreg("+"))

    screen:expect({
      grid = [[
  {NvimTreeSignColumn:  }{NvimTreeRootFolder:data}{NvimTreeNormal:                        }{NvimTreeWinSeparator:│}                                                 |
  {NvimTreeSignColumn:  }{NvimTreeFolderArrowOpen: }{NvimTreeOpenedFolderIcon:}{NvimTreeNormal: }{NvimTreeOpenedFolderName:d1}{NvimTreeNormal:                      }{NvimTreeWinSeparator:│}{1:~                                                }|
  {NvimTreeSignColumn:  }{NvimTreeIndentMarker:  }{NvimTreeFolderArrowClosed:  }{NvimTreeFileIcon:}{NvimTreeNormal: d1f1                  }{NvimTreeWinSeparator:│}{1:~                                                }|
  {NvimTreeSignColumn:  }{NvimTreeIndentMarker:  }{NvimTreeFolderArrowClosed:  }{NvimTreeFileIcon:}{NvimTreeNormal: }{NvimTreeCutHL:d1f2}{NvimTreeNormal:                  }{NvimTreeWinSeparator:│}{1:~                                                }|
  {NvimTreeSignColumn:  }{NvimTreeFolderArrowOpen: }{NvimTreeOpenedFolderIcon:}{NvimTreeNormal: }{NvimTreeCutHL:d2}{NvimTreeNormal:                      }{NvimTreeWinSeparator:│}{1:~                                                }|
  {NvimTreeSignColumn:  }{NvimTreeIndentMarker:  }{NvimTreeFolderArrowClosed:  }{NvimTreeFileIcon:}{NvimTreeNormal: d2f1                  }{NvimTreeWinSeparator:│}{1:~                                                }|
  {NvimTreeSignColumn:  }{NvimTreeFolderArrowClosedCL:^  }{NvimTreeFileIconCL:}{NvimTreeNormalCL: }{NvimTreeCutHLCL:f1}{NvimTreeNormalCL:                      }{NvimTreeWinSeparator:│}{1:~                                                }|
  {NvimTreeSignColumn:  }{NvimTreeFolderArrowClosed:  }{NvimTreeFileIcon:}{NvimTreeNormal: f2                      }{NvimTreeWinSeparator:│}{1:~                                                }|
  {NvimTreeEndOfBuffer:~                             }{NvimTreeWinSeparator:│}{1:~                                                }|*15
  {NvimTreeStatusLine:NvimTree_1 [-]                 }{2:[No Name]                                        }|
    ]],
      messages = { { content = { { "[NvimTree] 3 nodes cut to clipboard." } }, history = true, kind = "echomsg" } },
    })
  end)
end)

-- vim:colorcolumn=80
