# nvim-tree Functional Testing

<!--
https://github.com/jonschlinkert/markdown-toc
markdown-toc --bullets "-" -i test/nvt/func/README.md
-->

<!-- toc -->

- [Quick Start](#quick-start)
  - [Run All The Tests](#run-all-the-tests)
  - [Add To An Existing Suite](#add-to-an-existing-suite)
  - [Create a New Test Suite](#create-a-new-test-suite)
- [Overview](#overview)
  - [Test Framework](#test-framework)
  - [Test Suites](#test-suites)
  - [Modules](#modules)
  - [Directories](#directories)
    - [Test Runner](#test-runner)
    - [Test Instances](#test-instances)
    - [Logs](#logs)
  - [Execution](#execution)
  - [Nvim Versions And Operating Systems](#nvim-versions-and-operating-systems)
    - [`0.12`](#012)
    - [`0.11`](#011)
    - [`0.10`](#010)
- [Live: Generate Test Data](#live-generate-test-data)
- [Test Inputs](#test-inputs)
  - [Key Feeding](#key-feeding)
  - [Direct Lua Execution](#direct-lua-execution)
- [Test Assertions](#test-assertions)
  - [Simple](#simple)
  - [Screen](#screen)
    - [Text Only vs Highlighted](#text-only-vs-highlighted)
    - [Grid](#grid)
      - [Text Only](#text-only)
      - [Highlighted](#highlighted)
    - [Command Line](#command-line)
    - [Messages](#messages)
  - [nvim-tree Events](#nvim-tree-events)
  - [n.exec_lua assert](#nexec_lua-assert)
- [Productivity Tips](#productivity-tips)
  - [Build The Test As Text Only First, Then Highlighted](#build-the-test-as-text-only-first-then-highlighted)
  - [Data Dirs Next To Spec](#data-dirs-next-to-spec)
  - [Have All The Nvim Versions](#have-all-the-nvim-versions)

<!-- tocstop -->

# Quick Start

## Run All The Tests

[Execution](#execution): `scripts/functionaltest -a`

## Add To An Existing Suite

- Create a new `t.it`, optionally in a new `t.describe`
- Plan your test: [Live: Generate Test Data](#live-generate-test-data)
  - `scripts/functionaltest -l test/nvt/func/.../<foo_data>`
  - perform test actions and record as `nf.feed_sync`
  - dump the `screen:expect` with `<leader>u`
- Add further [Test Assertions](#test-assertions)
- [Execution](#execution): `scripts/functionaltest.sh -t test/nvt/func/.../<foo_spec.lua>`

## Create a New Test Suite

- Create a new spec file e.g. `test/nvt/func/foo/bar_spec.lua`
- (optionally) create a test data directory e.g. `test/nvt/func/foo/bar_data`
  - Populate it with files and directories
- Copy contents of an existing spec file to get started
  - Clean out `nf.create_session` arguments
  - Set the `data` directory
- [Add To An Existing Suite](#add-to-an-existing-suite)

# Overview

## Test Framework

Nvim's functional test framework is used. Useful references:

- `:help dev-test-plugin`
- Nvim `test/functional/ui/screen.lua`: contains the bulk of the functional test documentation

nvim-tree test instances have:

- `_G._nvim_test_id` set to individual test id `TXXX`

## Test Suites

Test suites reside in `test/nvt/func`, with:

- a `_spec.lua` file containing multiple tests.
- an optional `_data` directory containing test data: files and directories

Test suites are loosely grouped in a directory structure matching API.

## Modules

Most modules are conventionally required with one or two letters.

Nvim, common:

- `n`: `test.functional.testnvim`: fixtures
- `t`: `test.testutil`: mostly assertions, must be requried via `nf.require_testutil`
- `screen`: `test.functional.ui.screen`: test instance container, instantiated by `nf.create_session`

nvim-tree specific:

- `nf`: `test.nvt.func.fixtures`: fixtures
- `na`: `test.nvt.func.asserts`: assertions
- `nu`: `test.nvt.func.util`: common to live and test instances

## Directories

nvim-tree source root is the current directory

Nvim sources must be provided at one of these locations, [Execution](#execution) will prompt with instructions. lua-language-server will add it as a workpsace library.

- `$DIR_NVIM_SRC`
- `deps/neovim-stable` (default, ignored by git)

Fetch with a shallow clone rather than a tarball: without `.git` every Nvim build regenerates its version and relinks `nvim`, which is slow.

### Test Runner

The test runner is a single neovim instance executed in the current directory, with a lifespan of the entire test run.

nvim-tree source are available on the `&runtimepath` of both the runner and instances. The exception is Nvim `0.11`: nvim-tree source is on the runner's `package.path`

### Test Instances

Test instances always execute under the hardcoded `/tmp/nvt_func` directory, so that assertions match that root folder. Removed before each test and after successful test execution.

If the `data` directory is passed to `nf.create_session`, it will be copied to `/tmp/nvt_func/data` and the test instance will execute in that directory.

`/tmp` may be a symlink e.g. `/private/tmp` on macOS, in which case the instance sees the resolved path `u.root`. Expected paths should be written as `/tmp/nvt_func/...` and wrapped:

- `nf.resolve("/tmp/nvt_func/data/f1")` for strings: messages, events, cmdline, clipboard etc.
- `#nf.resolve("/tmp/nvt_func/data/f1")` for a cmdline `pos` at the end of a path
- `nf.resolve_grid([[...]])` for the rare `grid` containing a path e.g. a buffer name in a statusline, which also adjusts the padding following the path

Test instances will run with `$XDG_CACHE_HOME`, `$XDG_CONFIG_HOME`, `$XDG_DATA_HOME` and `$XDG_STATE_HOME` under `/tmp/nvt_func_xdg`. Removed before test run and after successful test execution.

### Logs

When nvim-tree `log.enable` is set, individual test logs will be persistently located at `/tmp/nvt_test.TXX.log`, not `stdpath("log")`

Test runner logs will be appended to `/tmp/nvt_test.runner.log` only when Nvim is built with `CMAKE_BUILD_TYPE=Debug`. Removed before test run and after successful test execution.

## Execution

The test harness `scripts/functionaltest.sh` is used to run one or many tests or a live test instance for generating test data.

See `scripts/functionaltest.sh -h`

It will prompt with instructions to clone or supply Nvim sources if needed.

Test instance sockets are created in `$XDG_RUNTIME_DIR`, which is set to `/tmp/nvt_run.<uid>` when unset e.g. on macOS, as unix socket paths are limited to 103 characters.

`scripts/functionaltest.sh -a` executes all tests

`scripts/functionaltest.sh -t <foo_spec.lua>` executes a single test

`scripts/functionaltest.sh -t <dir>` executes all tests in a directory

## Nvim Versions And Operating Systems

Tests are executed against versions `0.11` to `nightly` in CI, in the `ubuntu-latest` and `xcode-XX` (macos) containers.

Test with a specific version by using `$DIR_NVIM_SRC` checked out at the tag under test e.g.

```sh
DIR_NVIM_SRC="${HOME}/src/neovim/v0.11.7" scripts/functionaltest.sh -a
```

### `0.12`

Minimal compatibility shims are required, see `test/nvt/compat/012.lua`

### `0.11`

Significant compatibility shims are required, see `test/nvt/compat/011.lua`, mostly relating to the barebones messages and cmdline expectations, which were significantly improved in 0.12

0.11 runs using the older busted test runner: `vim.fn` and many others are not available in the runner context. Use `n.fn` instead, which uses the test instance. Notably missing is `vim.fn.has`; test for 0.11 via the presence of the environment variable `os.getenv("NVIM_011")`

The number of shims renders 0.11 testing quite fragile and may interfere with writing tests that are reasonable for 0.12 onwards. Its existence may need to be revisited.

### `0.10`

Testing is not possible as `n.exec_lua` only operates with strings, not functions.

# Live: Generate Test Data

Execute `scripts/functionaltest.sh -l [ <data dir> ]`

This will open an interactive Nvim instance using the version under test. It closely matches the test headless session, using the init: `test/func/init_live.lua`. Add any test specific config to `require("nvim-tree").setup` when needed.

If a `data` directory is given, it will be recursively copied to cwd `/tmp/nvt_func/data` otherwise uses empty cwd `/tmp/nvt_func`

Mappings:

- `<Leader>u` to dump a `screen:expect` to `/tmp/nvt_live_dump.txt` and `vim.ui.open` it
- `<Leader>r` to resize the screen to 80 x 24, to match tests
- `<Leader>o` to execute `api.tree.open()`

Generate the data:

- Start a new live session for the test e.g. `scripts/functionaltest.sh -l test/nvt/func/fs/paste_data`
- Perform the actions to be tested
  - Note as `nf.feed_sync` for the test
- `<Leader>u` to dump the entire screen to `/tmp/nvt_live_dump.txt` and `vim.ui.open` it
  - This dump is a complete `screen:expect` that can be pasted into the test

Paths under the resolved test root e.g. `/private/tmp/nvt_func` are written as `/tmp/nvt_func` and wrapped in `nf.resolve` / `nf.resolve_grid`, see [Directories](#directories).

# Test Inputs

## Key Feeding

The Nvim functional test framework's inputs are handled asynchronously via the commonly used `t.feed` (non-deferred). It will execute all the inputs _immediately_ without waiting for them to complete, most notably lua callbacks such as nvim-tree mappings, as well as some visual mode operations. See `:help api-fast`

Use `nf.feed_sync` to feed keys synchronously (deferred), blocking the runner until the the test instance's main loop is complete.

## Direct Lua Execution

Execute lua inside the test instance by passing a function to `n.exec_lua`

This function has little context: data must be passed to the function, modules must be required and it is extremely limited in what it can return.

It is usually more practical to feed a command instead e.g. `:NvimTreeOpen<CR>"` instead of calling `api.tree.open`

If necessary, [n.exec_lua assert](#nexec_lua-assert) may be used.

# Test Assertions

## Simple

Simple assertions are done using `t.eq` and other functions in `t`, see `:help dev-test`

Additional nvim-tree specific assertions are provided e.g. `na.path_exists`

Please avoid direct use of lua `assert`, except when unavoidable: [n.exec_lua assert](#nexec_lua-assert)

## Screen

`screen:expect` is the main assertion mechanism, validating the contents of the entire screen, message area, command line etc.,

Nvim `test/functional/ui/screen.lua` documentation is very detailed and useful.

`expect` will continually validate the contents of the screen after each update until it matches the expected. This allows for for asynchronous updates such as git/filesystem changes, however it will timeout and fail if the expected state is not reached after `Expect.timeout` ms, default `3500`.

### Text Only vs Highlighted

`screen:expect` by default asserts the highlights and extmarks in the `grid`, however they can be difficult to prepare and read. `attr_ids = {}` disables this behaviour.

nvim-tree usually asserts only text, asserting highlights only when necessary for the test e.g. copy, git status.

_Important_: `attr_ids = {}` should always be set even when not asserting `grid`. The performance impact of asserting attributes is ~8x

Unique nvim-tree highlight groups for assertion are defined during `nf.create_session`. An addition variant for each group is created with the cursor line suffixed `CL` e.g. `NvimTreeFileIconCL` for file icons within the cursor line.

### Grid

#### Text Only

The dumped `screen:expect`, see [Live: Generate Test Data](#live-generate-test-data), may be pasted directly into the test,

Example, note `attr_ids = {}`:

```lua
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
```

#### Highlighted

Removal of `attr_ids = {}` from the `screen:expect` will assert highlights and extmarks in `grid`.

See [Text Only vs Highlighted](#text-only-vs-highlighted) for functest specific `NvimTree*` highlight groups to expect.

Test specific highlight groups may be added via `nf.create_session` `test.nvt.func.fixtures.HiDefs`

It is completely impractical to hand write this `screen:expect` `grid`, see [Build The Test As Text Only First, Then Highlighted](#build-the-test-as-text-only-first-then-highlighted)

Example, note missing `attr_ids`:

```lua
    screen:expect({
      messages = { { content = { { "[NvimTree]\n\n", } }, history = true, kind = "echomsg", } },
      grid = [[
{NvimTreeSignColumn:  }{NvimTreeRootFolder:data}{NvimTreeNormal:                        }{NvimTreeWinSeparator:│}                                                 |
{NvimTreeSignColumn:  }{NvimTreeFolderArrowOpen: }{NvimTreeOpenedFolderIcon:}{NvimTreeNormal: }{NvimTreeOpenedFolderName:d1}{NvimTreeNormal:                      }{NvimTreeWinSeparator:│}{1:~                                                }|
{NvimTreeSignColumn:  }{NvimTreeIndentMarker:  }{NvimTreeFolderArrowClosed:  }{NvimTreeFileIcon:}{NvimTreeNormal: d1f1                  }{NvimTreeWinSeparator:│}{1:~                                                }|
{NvimTreeSignColumn:  }{NvimTreeIndentMarker:  }{NvimTreeFolderArrowClosed:  }{NvimTreeFileIcon:}{NvimTreeNormal: d1f2                  }{NvimTreeWinSeparator:│}{1:~                                                }|
{NvimTreeSignColumn:  }{NvimTreeFolderArrowClosed: }{NvimTreeClosedFolderIcon:}{NvimTreeNormal: }{NvimTreeFolderName:d2}{NvimTreeNormal:                      }{NvimTreeWinSeparator:│}{1:~                                                }|
{NvimTreeSignColumn:  }{NvimTreeFolderArrowClosedCL:^ }{NvimTreeClosedFolderIconCL:}{NvimTreeNormalCL: }{NvimTreeFolderNameCL:d3}{NvimTreeNormalCL:                      }{NvimTreeWinSeparator:│}{1:~                                                }|
{NvimTreeSignColumn:  }{NvimTreeFolderArrowClosed:  }{NvimTreeFileIcon:}{NvimTreeNormal: f1                      }{NvimTreeWinSeparator:│}{1:~                                                }|
{NvimTreeSignColumn:  }{NvimTreeFolderArrowClosed:  }{NvimTreeFileIcon:}{NvimTreeNormal: f2                      }{NvimTreeWinSeparator:│}{1:~                                                }|
{NvimTreeEndOfBuffer:~                             }{NvimTreeWinSeparator:│}{1:~                                                }|*15
{NvimTreeStatusLine:NvimTree_1 [-]                 }{2:[No Name]                                        }|
  ]],
    })
```

### Command Line

`screen:expect` `cmdline` may be used to assert command line state. `ext_cmdline` must be enabled, e.g.

```lua
screen = nf.create_session({}, nil, nil, { ext_cmdline = true })
---
screen:expect({
  attr_ids = {},
  cmdline = { { prompt = "Create ", content = { { nf.resolve("/tmp/nvt_func/data/") } }, pos = #nf.resolve("/tmp/nvt_func/data/"), } },
})
```

### Messages

Test instances use `cmdheight=0`, so messages are not shown in the `grid`. Use `ext_messages` when messages need to be asserted.

In the case of complex or multiline messages, `test.functional.ui.screen.Opts` `ext_messages` may be used to capture messages for finer grained assertion. This will:

- implicitly set `ext_cmdline`
- remove the command line from the screen `grid`; which may need to be adjusted to match

e.g.

```lua
screen = nf.create_session({}, nil, nil, { ext_messages = true, })
---
screen:expect({
  attr_ids = {},
  messages = { { content = { { "[NvimTree] trash.cmd 'foobarbaz' is not an executable.", "WarningMsg" } }, history = true, kind = "echomsg" }, }
})
```

## nvim-tree Events

Specific nvim-tree events may be subscribed to via `nf.event_subscribe`, recorded as `test.nvt.func.fixtures.Event[]` and the entire collection asserted in order via `na.events_received`

After assertion, the collected events are cleared.

e.g.

```lua
local Event = require("nvim-tree._meta.api.events").Event
nf.event_subscribe(Event.FileRemoved)
nf.event_subscribe(Event.WillRemoveFile)
---
na.events_received({
  { event_type = "WillRemoveFile", payload = { fname = "/tmp/nvt_func/data/d 1/d 1 f 1", }, },
  { event_type = "FileRemoved",    payload = { fname = "/tmp/nvt_func/data/d 1/d 1 f 1", }, },
})
```

## n.exec_lua assert

In some cases it may not be feasible to return data from `n.exec_lua` to pass to a test framework assertion.

A standard lua `assert` maybe used, which will fail the test gracefully e.g.

```lua
assert(root:is(api.DirectoryNode), "root should be a DirectoryNode")
```

# Productivity Tips

## Build The Test As Text Only First, Then Highlighted

It is completely impractical to hand write a `screen:expect` `grid` that asserts highlighting.

1. Write the test as per [Text Only](#text-only)
2. Ensure the test passes.
3. Remove `attr_ids = {}`
3. The test will fail.
4. Use `Snapshot: screen:expect([[` contents from test log as the `grid`, visually validating that it matches the screen dump.

## Data Dirs Next To Spec

Sort just the functional tests so that the data and spec are together in the tree:

```lua
sorter = function(nodes)
  if #nodes > 0 and nodes[1].absolute_path:find("test/nvt/func", 1, true) then
    table.sort(nodes, function(a, b)
      return a.name <= b.name
    end)
  else
    return "name"
  end
end,
```

## Have All The Nvim Versions

Create built, persistent git worktrees for all Nvim versions:

```sh
#!/bin/sh

set -e

git clone git@github.com:neovim/neovim.git "${HOME}/src/neovim/master"

cd "${HOME}/src/neovim/master"

make CMAKE_BUILD_TYPE=Release

for tag in "stable" "v0.12.7" "v0.11.7" "v0.10.4"; do
	git worktree add "../${tag}" "${tag}"
	make -C "../${tag}" CMAKE_BUILD_TYPE=Release
done
```

Execute tests against a specific version e.g.

```sh
DIR_NVIM_SRC="${HOME}/src/neovim/v0.11.7" scripts/functionaltest.sh -a
```

Run a specific version of Nvim e.g.

```sh
VIMRUNTIME="${HOME}/src/neovim/v0.10.4/runtime" "${HOME}/src/neovim/v0.10.4/build/bin/nvim" --clean
```

