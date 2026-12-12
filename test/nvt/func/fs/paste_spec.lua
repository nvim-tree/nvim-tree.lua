local t = require("test.testutil")
local n = require("test.functional.testnvim")()
local nf = require("test.nvt.func.fixtures")
local na = require("test.nvt.func.asserts")

-- 0.12 global compatibility
---@diagnostic disable-next-line: inject-field, undefined-global
t.describe, t.it, t.before_each = t.describe or describe, t.it or it, t.before_each or before_each

--- @type test.functional.ui.screen
local screen


t.before_each(function()
  screen = nf.create_session({
    data = "test/nvt/func/fs/paste_data",
    screen_opts = {
      ext_cmdline = true,
      ext_messages = true,
      ext_linegrid = true,
    },
  })

  local Event = require("nvim-tree._meta.api.events").Event
  nf.event_subscribe(Event.NodeRenamed)
end)


t.describe("fs.paste copied", function()
  t.it("single file", function()
    nf.feed_sync({
      ":NvimTreeOpen<CR>",
      "<down><down><down><down>",
      "c",
      "<up>",
      "p",
    })

    screen:expect({
      attr_ids = {},
      cmdline = {},
      grid = [[
  data                        │                                                 |
    d1                      │~                                                |
    d2                      │~                                                |
    d3                      │~                                                |
       d3f1                  │~                                                |
  ^     f1                    │~                                                |
     f1                      │~                                                |
     f2                      │~                                                |
~                             │~                                                |*15
NvimTree_1 [-]                 [No Name]                                        |
    ]],
      messages = { { content = { { nf.resolve("[NvimTree] /tmp/nvt_func/data/f1 copied to clipboard.") } }, history = true, kind = "echomsg" } },
    })

    na.path_exists("file", nf.resolve("/tmp/nvt_func/data/f1"))
    na.path_exists("file", nf.resolve("/tmp/nvt_func/data/d3/f1"))
  end)


  t.it("multiple files", function()
    nf.feed_sync({
      ":NvimTreeOpen<CR>",
      "<down><down><down><down>",
      "<S-v>",
      "<down>",
      "c",
      "<up>",
      "<up>",
      "p",
    })

    screen:expect({
      attr_ids = {},
      cmdline = {},
      grid = [[
  data                        │                                                 |
    d1                      │~                                                |
    d2                      │~                                                |
    d3                      │~                                                |
       d3f1                  │~                                                |
       f1                    │~                                                |
  ^     f2                    │~                                                |
     f1                      │~                                                |
     f2                      │~                                                |
~                             │~                                                |*14
NvimTree_1 [-]                 [No Name]                                        |
        ]],
      messages = { { content = { { "[NvimTree] 2 nodes copied to clipboard." } }, history = true, kind = "echomsg" } },
    })

    na.path_exists("file", nf.resolve("/tmp/nvt_func/data/f1"))
    na.path_exists("file", nf.resolve("/tmp/nvt_func/data/f2"))
    na.path_exists("file", nf.resolve("/tmp/nvt_func/data/d3/f1"))
    na.path_exists("file", nf.resolve("/tmp/nvt_func/data/d3/f2"))
  end)


  t.it("single dir", function()
    nf.feed_sync({
      ":NvimTreeOpen<CR>",
      "<down>",
      "c",
      "<down>",
      "p",
      "<CR>",
    })

    screen:expect({
      attr_ids = {},
      cmdline = {},
      grid = [[
  data                        │                                                 |
    d1                      │~                                                |
    d2                      │~                                                |
  ^    d1                    │~                                                |
         d1f1                │~                                                |
         d1f2                │~                                                |
      d3                    │~                                                |
       f2                    │~                                                |
    d3                      │~                                                |
     f1                      │~                                                |
     f2                      │~                                                |
~                             │~                                                |*12
NvimTree_1 [-]                 [No Name]                                        |
    ]],
      messages = { { content = { { nf.resolve("[NvimTree] /tmp/nvt_func/data/d1 copied to clipboard.") } }, history = true, kind = "echomsg" } },
    })

    na.path_exists("directory", nf.resolve("/tmp/nvt_func/data/d2/d1"))
    na.path_exists("file",      nf.resolve("/tmp/nvt_func/data/d2/d1/d1f1"))
    na.path_exists("file",      nf.resolve("/tmp/nvt_func/data/d2/d1/d1f2"))

    na.path_exists("directory", nf.resolve("/tmp/nvt_func/data/d1"))
  end)


  t.it("single dir conflict resolved", function()
    nf.feed_sync({
      ":NvimTreeOpen<CR>",
      "<down>",
      "c",
      "<up>",
      "p",
    })

    screen:expect({
      attr_ids = {},
      cmdline = { { prompt = "Rename to ", content = { { nf.resolve("/tmp/nvt_func/data/d1") } }, pos = #nf.resolve("/tmp/nvt_func/data/d1"), } },
      messages = { { content = { { nf.resolve("[NvimTree] /tmp/nvt_func/data/d1 copied to clipboard.") } }, history = true, kind = "echomsg" } },
    })

    nf.feed_sync({
      "_copy<CR>",
      "<CR>",
    })

    screen:expect({
      attr_ids = {},
      grid = [[
  data                        │                                                 |
    d1                      │~                                                |
  ^  d1_copy                 │~                                                |
       d1f1                  │~                                                |
       d1f2                  │~                                                |
    d2                      │~                                                |
    d3                      │~                                                |
     f1                      │~                                                |
     f2                      │~                                                |
~                             │~                                                |*14
NvimTree_1 [-]                 [No Name]                                        |
    ]],
    })

    na.path_exists("directory", nf.resolve("/tmp/nvt_func/data/d1"))
    na.path_exists("file",      nf.resolve("/tmp/nvt_func/data/d1/d1f1"))
    na.path_exists("file",      nf.resolve("/tmp/nvt_func/data/d1/d1f2"))

    na.path_exists("directory", nf.resolve("/tmp/nvt_func/data/d1_copy"))
    na.path_exists("file",      nf.resolve("/tmp/nvt_func/data/d1_copy/d1f1"))
    na.path_exists("file",      nf.resolve("/tmp/nvt_func/data/d1_copy/d1f1"))
  end)


  t.it("single dir conflict cancelled", function()
    nf.feed_sync({
      ":NvimTreeOpen<CR>",
      "<down>",
      "c",
      "<up>",
      "p",
    })

    screen:expect({
      attr_ids = {},
      cmdline = { { prompt = "Rename to ", content = { { nf.resolve("/tmp/nvt_func/data/d1") } }, pos = #nf.resolve("/tmp/nvt_func/data/d1"), } },
      messages = { { content = { { nf.resolve("[NvimTree] /tmp/nvt_func/data/d1 copied to clipboard.") } }, history = true, kind = "echomsg" } },
    })

    nf.feed_sync({
      "<Esc>",
    })

    screen:expect({
      attr_ids = {},
      cmdline = { { abort = true } },
      messages = { { content = {}, kind = "empty" } },
    })

    nf.feed_sync({
      "gg",
      "E",
    })

    screen:expect({
      attr_ids = {},
      cmdline = {},
      grid = [[
  ^data                        │                                                 |
    d1                      │~                                                |
       d1f1                  │~                                                |
       d1f2                  │~                                                |
    d2                      │~                                                |
      d3                    │~                                                |
         d3f1                │~                                                |
       f2                    │~                                                |
    d3                      │~                                                |
       d3f1                  │~                                                |
     f1                      │~                                                |
     f2                      │~                                                |
~                             │~                                                |*11
NvimTree_1 [-]                 [No Name]                                        |
    ]],
    })
  end)


  t.it("single dir conflict second conflict overwrite", function()
    nf.feed_sync({
      ":NvimTreeOpen<CR>",
      "<down>",
      "c",
      "<up>",
      "p",
    })

    screen:expect({
      attr_ids = {},
      cmdline = { { prompt = "Rename to ", content = { { nf.resolve("/tmp/nvt_func/data/d1") } }, pos = #nf.resolve("/tmp/nvt_func/data/d1"), } },
      messages = { { content = { { nf.resolve("[NvimTree] /tmp/nvt_func/data/d1 copied to clipboard.") } }, history = true, kind = "echomsg" } },
    })

    nf.feed_sync({
      "<BS>2<CR>"
    })

    screen:expect({
      attr_ids = {},
      cmdline = { { prompt = nf.resolve("Overwrite /tmp/nvt_func/data/d2 ? R(ename)/y/n: "), content = { { "" } }, pos = 0, } },
    })

    nf.feed_sync({
      "y<CR>",
    })

    screen:expect({
      attr_ids = {},
      grid = [[
  data                        │                                                 |
    d1                      │~                                                |
  ^  d2                      │~                                                |
    d3                      │~                                                |
     f1                      │~                                                |
     f2                      │~                                                |
~                             │~                                                |*17
NvimTree_1 [-]                 [No Name]                                        |
    ]],
      messages = { { content = { { nf.resolve("[NvimTree] Could not copy /tmp/nvt_func/data/d1 - EEXIST: file already exists: /tmp/nvt_func/data/d2"), "ErrorMsg" } }, history = true, kind = "echoerr" } },
    })
  end)


  t.it("single dir conflict second conflict cancel", function()
    nf.feed_sync({
      ":NvimTreeOpen<CR>",
      "<down>",
      "c",
      "<up>",
      "p",
    })

    screen:expect({
      attr_ids = {},
      cmdline = { { prompt = "Rename to ", content = { { nf.resolve("/tmp/nvt_func/data/d1") } }, pos = #nf.resolve("/tmp/nvt_func/data/d1"), } },
      messages = { { content = { { nf.resolve("[NvimTree] /tmp/nvt_func/data/d1 copied to clipboard.") } }, history = true, kind = "echomsg" } },
    })

    nf.feed_sync({
      "<BS>2<CR>",
    })

    screen:expect({
      attr_ids = {},
      cmdline = { { prompt = nf.resolve("Overwrite /tmp/nvt_func/data/d2 ? R(ename)/y/n: "), content = { { "" } }, pos = 0, } },
    })

    nf.feed_sync({
      "n<CR>",
      "gg",
      "E",
    })

    screen:expect({
      grid = [[
  {NvimTreeSignColumn:  }{NvimTreeRootFolderCL:^data}{NvimTreeNormalCL:                        }{NvimTreeWinSeparator:│}                                                 |
  {NvimTreeSignColumn:  }{NvimTreeFolderArrowOpen: }{NvimTreeOpenedFolderIcon:}{NvimTreeNormal: }{NvimTreeOpenedFolderName:d1}{NvimTreeNormal:                      }{NvimTreeWinSeparator:│}{1:~                                                }|
  {NvimTreeSignColumn:  }{NvimTreeIndentMarker:  }{NvimTreeFolderArrowClosed:  }{NvimTreeFileIcon:}{NvimTreeNormal: d1f1                  }{NvimTreeWinSeparator:│}{1:~                                                }|
  {NvimTreeSignColumn:  }{NvimTreeIndentMarker:  }{NvimTreeFolderArrowClosed:  }{NvimTreeFileIcon:}{NvimTreeNormal: d1f2                  }{NvimTreeWinSeparator:│}{1:~                                                }|
  {NvimTreeSignColumn:  }{NvimTreeFolderArrowOpen: }{NvimTreeOpenedFolderIcon:}{NvimTreeNormal: }{NvimTreeOpenedFolderName:d2}{NvimTreeNormal:                      }{NvimTreeWinSeparator:│}{1:~                                                }|
  {NvimTreeSignColumn:  }{NvimTreeIndentMarker:  }{NvimTreeFolderArrowOpen: }{NvimTreeOpenedFolderIcon:}{NvimTreeNormal: }{NvimTreeOpenedFolderName:d3}{NvimTreeNormal:                    }{NvimTreeWinSeparator:│}{1:~                                                }|
  {NvimTreeSignColumn:  }{NvimTreeIndentMarker:    }{NvimTreeFolderArrowClosed:  }{NvimTreeFileIcon:}{NvimTreeNormal: d3f1                }{NvimTreeWinSeparator:│}{1:~                                                }|
  {NvimTreeSignColumn:  }{NvimTreeIndentMarker:  }{NvimTreeFolderArrowClosed:  }{NvimTreeFileIcon:}{NvimTreeNormal: f2                    }{NvimTreeWinSeparator:│}{1:~                                                }|
  {NvimTreeSignColumn:  }{NvimTreeFolderArrowOpen: }{NvimTreeOpenedFolderIcon:}{NvimTreeNormal: }{NvimTreeOpenedFolderName:d3}{NvimTreeNormal:                      }{NvimTreeWinSeparator:│}{1:~                                                }|
  {NvimTreeSignColumn:  }{NvimTreeIndentMarker:  }{NvimTreeFolderArrowClosed:  }{NvimTreeFileIcon:}{NvimTreeNormal: d3f1                  }{NvimTreeWinSeparator:│}{1:~                                                }|
  {NvimTreeSignColumn:  }{NvimTreeFolderArrowClosed:  }{NvimTreeFileIcon:}{NvimTreeNormal: f1                      }{NvimTreeWinSeparator:│}{1:~                                                }|
  {NvimTreeSignColumn:  }{NvimTreeFolderArrowClosed:  }{NvimTreeFileIcon:}{NvimTreeNormal: f2                      }{NvimTreeWinSeparator:│}{1:~                                                }|
  {NvimTreeEndOfBuffer:~                             }{NvimTreeWinSeparator:│}{1:~                                                }|*11
  {NvimTreeStatusLine:NvimTree_1 [-]                 }{2:[No Name]                                        }|
    ]],
    })
  end)


  t.it("single dir conflict second conflict resolved", function()
    nf.feed_sync({
      ":NvimTreeOpen<CR>",
      "<down>",
      "c",
      "<up>",
      "p",
    })

    screen:expect({
      attr_ids = {},
      cmdline = { { prompt = "Rename to ", content = { { nf.resolve("/tmp/nvt_func/data/d1") } }, pos = #nf.resolve("/tmp/nvt_func/data/d1"), } },
      messages = { { content = { { nf.resolve("[NvimTree] /tmp/nvt_func/data/d1 copied to clipboard.") } }, history = true, kind = "echomsg" } },
    })

    nf.feed_sync({
      "<BS>2<CR>",
    })

    screen:expect({
      attr_ids = {},
      cmdline = { { prompt = nf.resolve("Overwrite /tmp/nvt_func/data/d2 ? R(ename)/y/n: "), content = { { "" } }, pos = 0, } },
    })

    nf.feed_sync({
      "R<CR>",
    })

    screen:expect({
      attr_ids = {},
      cmdline = { { prompt = "Rename to ", content = { { nf.resolve("/tmp/nvt_func/data/d2") } }, pos = #nf.resolve("/tmp/nvt_func/data/d2"), } },
    })

    nf.feed_sync({
      "<BS>1_copy<CR>",
      "<CR>",
    })

    screen:expect({
      attr_ids = {},
      grid = [[
  data                        │                                                 |
    d1                      │~                                                |
  ^  d1_copy                 │~                                                |
       d1f1                  │~                                                |
       d1f2                  │~                                                |
    d2                      │~                                                |
    d3                      │~                                                |
     f1                      │~                                                |
     f2                      │~                                                |
~                             │~                                                |*14
NvimTree_1 [-]                 [No Name]                                        |
    ]],
    })
  end)


  t.it("multiple", function()
    nf.feed_sync({
      ":NvimTreeOpen<CR>",
      "<down>",
      "c",
      "<down><down><down>",
      "c",
      "<up><up>",
      "p",
      "<up><up>",
      "<CR>",
    })

    screen:expect({
      attr_ids = {},
      cmdline = {},
      grid = [[
  data                        │                                                 |
    d1                      │~                                                |
    d2                      │~                                                |
  ^    d1                    │~                                                |
         d1f1                │~                                                |
         d1f2                │~                                                |
      d3                    │~                                                |
       f1                    │~                                                |
       f2                    │~                                                |
    d3                      │~                                                |
     f1                      │~                                                |
     f2                      │~                                                |
~                             │~                                                |*11
NvimTree_1 [-]                 [No Name]                                        |
    ]],
      messages = { { content = { { nf.resolve("[NvimTree] /tmp/nvt_func/data/d1 copied to clipboard.") } }, history = true, kind = "echomsg" }, { content = { { nf.resolve("[NvimTree] /tmp/nvt_func/data/f1 copied to clipboard.") } }, history = true, kind = "echomsg" } },
    })

    na.path_exists("file",      nf.resolve("/tmp/nvt_func/data/d2/f1"))
    na.path_exists("directory", nf.resolve("/tmp/nvt_func/data/d2/d3"))
    na.path_exists("file",      nf.resolve("/tmp/nvt_func/data/d2/d3/d3f1"))
  end)


  t.it("multiple conflict no rename", function()
    nf.feed_sync({
      ":NvimTreeOpen<CR>",
      "<down>",
      "<s-v>",
      "G",
      "c",
      "<up><up><up>",
      "c",
      "p",
    })

    screen:expect({
      attr_ids = {},
      cmdline = { { prompt = "2 file(s) already exist. R(ename suffix)/y/n: ", content = { { "" } }, pos = 0, } },
      messages = { { content = { { "[NvimTree] 5 nodes copied to clipboard." } }, history = true, kind = "echomsg" }, { content = { { nf.resolve("[NvimTree] /tmp/nvt_func/data/d2 removed from clipboard.") } }, history = true, kind = "echomsg" } },
    })

    nf.feed_sync({
      "n<CR>",
    })

    screen:expect({
      attr_ids = {},
      grid = [[
  data                        │                                                 |
    d1                      │~                                                |
    d2                      │~                                                |
      d1                    │~                                                |
      d3                    │~                                                |
  ^     f1                    │~                                                |
       f2                    │~                                                |
    d3                      │~                                                |
     f1                      │~                                                |
     f2                      │~                                                |
~                             │~                                                |*13
NvimTree_1 [-]                 [No Name]                                        |
    ]],
    })

    na.path_exists("file",      nf.resolve("/tmp/nvt_func/data/d2/f1"))
    na.path_exists("file",      nf.resolve("/tmp/nvt_func/data/d2/f2"))
    na.path_exists("directory", nf.resolve("/tmp/nvt_func/data/d2/d3"))
    na.path_exists("file",      nf.resolve("/tmp/nvt_func/data/d2/d3/d3f1"))
  end)


  t.it("multiple conflict rename suffix", function()
    nf.feed_sync({
      ":NvimTreeOpen<CR>",
      "<down>",
      "<s-v>",
      "G",
      "c",
      "<up><up><up>",
      "c",
      "p",
    })

    screen:expect({
      attr_ids = {},
      cmdline = { { prompt = "2 file(s) already exist. R(ename suffix)/y/n: ", content = { { "" } }, pos = 0, } },
      messages = { { content = { { "[NvimTree] 5 nodes copied to clipboard." } }, history = true, kind = "echomsg" }, { content = { { nf.resolve("[NvimTree] /tmp/nvt_func/data/d2 removed from clipboard.") } }, history = true, kind = "echomsg" } },
    })

    nf.feed_sync({
      "r<CR>",
    })

    screen:expect({
      attr_ids = {},
      cmdline = { { prompt = "Suffix: ", content = { { "" } }, pos = 0, } },
    })

    nf.feed_sync({
      ".renamed<CR>",
    })

    screen:expect({
      attr_ids = {},
      grid = [[
  data                        │                                                 |
    d1                      │~                                                |
    d2                      │~                                                |
      d1                    │~                                                |
      d3                    │~                                                |
      d3.renamed            │~                                                |
       f1                    │~                                                |
       f2                    │~                                                |
  ^     f2.renamed            │~                                                |
    d3                      │~                                                |
     f1                      │~                                                |
     f2                      │~                                                |
~                             │~                                                |*11
NvimTree_1 [-]                 [No Name]                                        |
    ]],
    })

    na.path_exists("directory", nf.resolve("/tmp/nvt_func/data/d2/d1"))
    na.path_exists("directory", nf.resolve("/tmp/nvt_func/data/d2/d3"))
    na.path_exists("file",      nf.resolve("/tmp/nvt_func/data/d2/f1"))
    na.path_exists("file",      nf.resolve("/tmp/nvt_func/data/d2/f2"))

    na.path_exists("file",      nf.resolve("/tmp/nvt_func/data/d2/f2.renamed"))
    na.path_exists("directory", nf.resolve("/tmp/nvt_func/data/d2/d3.renamed"))
    na.path_exists("file",      nf.resolve("/tmp/nvt_func/data/d2/d3.renamed/d3f1"))
  end)


  t.it("multiple conflict rename cancel", function()
    nf.feed_sync({
      ":NvimTreeOpen<CR>",
      "<down>",
      "<s-v>",
      "G",
      "c",
      "<up><up><up>",
      "c",
      "p",
    })

    screen:expect({
      attr_ids = {},
      cmdline = { { prompt = "2 file(s) already exist. R(ename suffix)/y/n: ", content = { { "" } }, pos = 0, } },
      messages = { { content = { { "[NvimTree] 5 nodes copied to clipboard." } }, history = true, kind = "echomsg" }, { content = { { nf.resolve("[NvimTree] /tmp/nvt_func/data/d2 removed from clipboard.") } }, history = true, kind = "echomsg" } },
    })

    nf.feed_sync({
      "<CR>",
      "<CR>",
    })

    screen:expect({
      attr_ids = {},
      grid = [[
  data                        │                                                 |
    d1                      │~                                                |
    d2                      │~                                                |
      d1                    │~                                                |
      d3                    │~                                                |
  ^     f1                    │~                                                |
       f2                    │~                                                |
    d3                      │~                                                |
     f1                      │~                                                |
     f2                      │~                                                |
~                             │~                                                |*13
NvimTree_1 [-]                 [No Name]                                        |
    ]],
    })

    na.path_exists("directory", nf.resolve("/tmp/nvt_func/data/d2/d1"))
    na.path_exists("directory", nf.resolve("/tmp/nvt_func/data/d2/d3"))
    na.path_exists("file",      nf.resolve("/tmp/nvt_func/data/d2/d3/d3f1"))
    na.path_exists("file",      nf.resolve("/tmp/nvt_func/data/d2/f1"))
    na.path_exists("file",      nf.resolve("/tmp/nvt_func/data/d2/f2"))
  end)


  t.it("multiple conflict rename second conflict", function()
    nf.feed_sync({
      ":NvimTreeOpen<CR>",
      "<down><down>",
      "a",
      "f2.renamed<CR>",
    })

    na.path_exists("file", nf.resolve("/tmp/nvt_func/data/d2/f2.renamed"))

    nf.feed_sync({
      "W",
      "gg",
      "<down>",
      "<s-v>",
      "G",
      "c",
      "<up><up><up>",
      "c",
      "p",
    })

    screen:expect({
      attr_ids = {},
      cmdline = { { prompt = "2 file(s) already exist. R(ename suffix)/y/n: ", content = { { "" } }, pos = 0, } },
      messages = { { content = { { nf.resolve("[NvimTree] /tmp/nvt_func/data/d2/f2.renamed was properly created") } }, history = true, kind = "echomsg" }, { content = { { "[NvimTree] 5 nodes copied to clipboard." } }, history = true, kind = "echomsg" }, { content = { { nf.resolve("[NvimTree] /tmp/nvt_func/data/d2 removed from clipboard.") } }, history = true, kind = "echomsg" } },
    })

    nf.feed_sync({
      "<CR>",
      ".renamed<CR>",
    })

    screen:expect({
      attr_ids = {},
      cmdline = { { prompt = nf.resolve("Overwrite /tmp/nvt_func/data/d2/f2.renamed ? R(ename)/y/n: "), content = { { "" } }, pos = 0, } },
    })

    nf.feed_sync({
      "<CR>",
      ".again<CR>",
    })


    screen:expect({
      attr_ids = {},
      grid = [[
  data                        │                                                 |
    d1                      │~                                                |
    d2                      │~                                                |
      d1                    │~                                                |
      d3                    │~                                                |
      d3.renamed            │~                                                |
       f1                    │~                                                |
       f2                    │~                                                |
       f2.renamed            │~                                                |
  ^     f2.renamed.again      │~                                                |
    d3                      │~                                                |
     f1                      │~                                                |
     f2                      │~                                                |
~                             │~                                                |*10
NvimTree_1 [-]                 [No Name]                                        |
    ]],
    })
    --
    na.path_exists("directory", nf.resolve("/tmp/nvt_func/data/d2/d1"))
    na.path_exists("directory", nf.resolve("/tmp/nvt_func/data/d2/d3"))
    na.path_exists("file",      nf.resolve("/tmp/nvt_func/data/d2/f1"))
    na.path_exists("file",      nf.resolve("/tmp/nvt_func/data/d2/f2"))

    na.path_exists("file",      nf.resolve("/tmp/nvt_func/data/d2/f2.renamed"))
    na.path_exists("file",      nf.resolve("/tmp/nvt_func/data/d2/f2.renamed.again"))
    na.path_exists("directory", nf.resolve("/tmp/nvt_func/data/d2/d3.renamed"))
    na.path_exists("file",      nf.resolve("/tmp/nvt_func/data/d2/d3.renamed/d3f1"))
  end)


  t.it("multiple conflict overwrite", function()
    nf.feed_sync({
      ":NvimTreeOpen<CR>",
      "<down>",
      "<s-v>",
      "G",
      "c",
      "<up><up><up>",
      "c",
      "p",
    })

    screen:expect({
      attr_ids = {},
      cmdline = { { prompt = "2 file(s) already exist. R(ename suffix)/y/n: ", content = { { "" } }, pos = 0, } },
      messages = { { content = { { "[NvimTree] 5 nodes copied to clipboard." } }, history = true, kind = "echomsg" }, { content = { { nf.resolve("[NvimTree] /tmp/nvt_func/data/d2 removed from clipboard.") } }, history = true, kind = "echomsg" } },
    })

    nf.feed_sync({
      "y<CR>",
    })

    screen:expect({
      attr_ids = {},
      grid = [[
  data                        │                                                 |
    d1                      │~                                                |
    d2                      │~                                                |
      d1                    │~                                                |
      d3                    │~                                                |
       f1                    │~                                                |
  ^     f2                    │~                                                |
    d3                      │~                                                |
     f1                      │~                                                |
     f2                      │~                                                |
~                             │~                                                |*13
NvimTree_1 [-]                 [No Name]                                        |
    ]],
      messages = { { content = { { nf.resolve("[NvimTree] Could not copy /tmp/nvt_func/data/d3 - EEXIST: file already exists: /tmp/nvt_func/data/d2/d3"), "ErrorMsg" } }, history = true, kind = "echoerr" } },
    })

    na.path_exists("directory", nf.resolve("/tmp/nvt_func/data/d2/d1"))
    na.path_exists("directory", nf.resolve("/tmp/nvt_func/data/d2/d3"))
    na.path_exists("file",      nf.resolve("/tmp/nvt_func/data/d2/f1"))
    na.path_exists("file",      nf.resolve("/tmp/nvt_func/data/d2/f2"))
  end)
end)



t.describe("fs.paste cut", function()
  t.it("single dir", function()
    nf.feed_sync({
      ":NvimTreeOpen<CR>",
      "<down>",
      "x",
      "<down>",
      "p",
      "<CR>",
    })

    screen:expect({
      attr_ids = {},
      grid = [[
  data                        │                                                 |
    d2                      │~                                                |
  ^    d1                    │~                                                |
         d1f1                │~                                                |
         d1f2                │~                                                |
      d3                    │~                                                |
       f2                    │~                                                |
    d3                      │~                                                |
     f1                      │~                                                |
     f2                      │~                                                |
~                             │~                                                |*13
NvimTree_1 [-]                 [No Name]                                        |
    ]],
      messages = { { content = { { nf.resolve("[NvimTree] /tmp/nvt_func/data/d1 cut to clipboard.") } }, history = true, kind = "echomsg" } },
    })

    na.path_exists("directory", nf.resolve("/tmp/nvt_func/data/d2/d1"))
    na.path_exists("file",      nf.resolve("/tmp/nvt_func/data/d2/d1/d1f1"))
    na.path_exists("file",      nf.resolve("/tmp/nvt_func/data/d2/d1/d1f2"))

    na.not_path_exists(nf.resolve("/tmp/nvt_func/data/d1"))

    na.events_received({ {
      event_type = "NodeRenamed",
      payload = {
        old_name = nf.resolve("/tmp/nvt_func/data/d1"),
        new_name = nf.resolve("/tmp/nvt_func/data/d2/d1"),
      },
    }, })
  end)


  t.it("single file", function()
    nf.feed_sync({
      ":NvimTreeOpen<CR>",
      "<down><down><down><down>",
      "x",
      "<CR>",
      "<C-W><C-W>",
      "<up>",
      "p",
    })

    screen:expect({
      attr_ids = {},
      grid = nf.resolve_grid([[
  data                        │f1                                               |
    d1                      │~                                                |
    d2                      │~                                                |
    d3                      │~                                                |
       d3f1                  │~                                                |
  ^     f1                    │~                                                |
     f2                      │~                                                |
~                             │~                                                |*16
NvimTree_1 [-]                 /tmp/nvt_func/data/d3/f1                         |
    ]]),
      messages = { { content = { { nf.resolve("[NvimTree] /tmp/nvt_func/data/f1 cut to clipboard.") } }, history = true, kind = "echomsg" } },
    })

    na.path_exists("file", nf.resolve("/tmp/nvt_func/data/d3/f1"))

    na.not_path_exists(nf.resolve("/tmp/nvt_func/data/f1"))

    na.events_received({ {
      event_type = "NodeRenamed",
      payload = {
        old_name = nf.resolve("/tmp/nvt_func/data/f1"),
        new_name = nf.resolve("/tmp/nvt_func/data/d3/f1"),
      },
    }, })

    na.buf_exists(nf.resolve("/tmp/nvt_func/data/d3/f1"))
  end)


  t.it("api node under cursor", function()
    nf.feed_sync({
      ":NvimTreeOpen<CR>",
      "<down>",
      "x",
      "<down>",
    })

    n.exec_lua(function()
      require("nvim-tree.api").fs.paste()
    end)

    screen:expect({
      attr_ids = {},
      grid = [[
  data                        │                                                 |
    d2                      │~                                                |
  ^    d1                    │~                                                |
      d3                    │~                                                |
       f2                    │~                                                |
    d3                      │~                                                |
     f1                      │~                                                |
     f2                      │~                                                |
~                             │~                                                |*15
NvimTree_1 [-]                 [No Name]                                        |
    ]],
      messages = { { content = { { nf.resolve("[NvimTree] /tmp/nvt_func/data/d1 cut to clipboard.") } }, history = true, kind = "echomsg" } },
    })

    na.path_exists("directory", nf.resolve("/tmp/nvt_func/data/d2/d1"))
    na.path_exists("file",      nf.resolve("/tmp/nvt_func/data/d2/d1/d1f1"))
    na.path_exists("file",      nf.resolve("/tmp/nvt_func/data/d2/d1/d1f2"))

    na.not_path_exists(nf.resolve("/tmp/nvt_func/data/d1"))

    na.events_received({ {
      event_type = "NodeRenamed",
      payload = {
        old_name = nf.resolve("/tmp/nvt_func/data/d1"),
        new_name = nf.resolve("/tmp/nvt_func/data/d2/d1"),
      },
    }, })
  end)


  t.it("api node specified", function()
    nf.feed_sync({
      ":NvimTreeOpen<CR>",
      "<down>",
      "x",
    })

    n.exec_lua(function()
      local api = require("nvim-tree.api")
      local explorer = api.tree.get_nodes()
      local node = explorer and explorer.nodes[3] -- d3
      api.fs.paste(node)
    end)

    screen:expect({
      attr_ids = {},
      grid = [[
  data                        │                                                 |
    d2                      │~                                                |
    d3                      │~                                                |
  ^    d1                    │~                                                |
       d3f1                  │~                                                |
     f1                      │~                                                |
     f2                      │~                                                |
~                             │~                                                |*16
NvimTree_1 [-]                 [No Name]                                        |
    ]],
      messages = { { content = { { nf.resolve("[NvimTree] /tmp/nvt_func/data/d1 cut to clipboard.") } }, history = true, kind = "echomsg" } },
    })

    na.path_exists("directory", nf.resolve("/tmp/nvt_func/data/d3/d1"))
    na.path_exists("file",      nf.resolve("/tmp/nvt_func/data/d3/d1/d1f1"))
    na.path_exists("file",      nf.resolve("/tmp/nvt_func/data/d3/d1/d1f2"))

    na.not_path_exists(nf.resolve("/tmp/nvt_func/data/d1"))

    na.events_received({ {
      event_type = "NodeRenamed",
      payload = {
        old_name = nf.resolve("/tmp/nvt_func/data/d1"),
        new_name = nf.resolve("/tmp/nvt_func/data/d3/d1"),
      },
    }, })
  end)
end)

-- vim:colorcolumn=80
