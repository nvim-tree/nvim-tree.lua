all: lint style check

#
# mandatory checks
#
lint: luacheck

style: style-check style-check-test style-doc

check: luals-check luals-check-test

#
# subtasks
#
luacheck:
	luacheck --codes --quiet lua --exclude-files "**/_meta/**"
	luacheck --codes --quiet test

style-check:
	scripts/luals-check.sh codestyle-check lua
	scripts/luals-check.sh codestyle-check scripts

style-check-test:
	scripts/luals-check.sh codestyle-check test

style-doc:
	scripts/doc-comments.sh

luals-check:
	scripts/luals-check.sh lua
	scripts/luals-check.sh scripts

luals-check-test:
	scripts/luals-check.sh test

#
# format
#
format-fix:
	CodeFormat format --config .editorconfig --workspace lua
	CodeFormat format --config .editorconfig --workspace test

format-check:
	CodeFormat format --config .editorconfig --workspace lua
	git diff --exit-code lua
	CodeFormat format --config .editorconfig --workspace test
	git diff --exit-code test

#
# utility
#
help-update:
	scripts/vimdoc.sh doc
	scripts/help-defaults.sh

#
# CI
#
help-check: help-update
	git diff --exit-code doc/nvim-tree-lua.txt

# Runs plugin tests with the Nvim test harness, see ":help dev-test-plugin".
#
# Copy this file to your plugin (as "Makefile", or "include" it from yours), then:
#   make test
#   make test TEST_FILE=test/foo_spec.lua TEST_FILTER=foo
#   make test NVIM_PRG=/path/to/bin/nvim
#
#  TODO:
#  - https://github.com/neovim/neovim/issues/34592

NVIM_PRG = $(DIR_NVIM_SRC)/build/bin/nvim
TEST_FILE ?= test
TEST_FILTER ?=
# Git ref of the harness modules: should match $(NVIM_PRG).
# Cached in .deps/ ("rm -rf .deps" to update).
NVIM_TEST_VERSION ?= master
NVIM_TEST_URL ?= https://raw.githubusercontent.com/neovim/neovim/$(NVIM_TEST_VERSION)/test
TEST_DEPS := .deps/neovim/$(NVIM_TEST_VERSION)

# Downloads to a temp dir, renamed after all downloads succeed.
$(TEST_DEPS):
	rm -rf "$@.tmp"
	curl --parallel --fail --location --silent --show-error --create-dirs \
		--output "$@.tmp/test/#1" "$(NVIM_TEST_URL)/{\
	assert.lua,\
	client/rpc_stream.lua,\
	client/session.lua,\
	client/uv_stream.lua,\
	functional/preload.lua,\
	functional/testnvim.lua,\
	functional/testnvim/exec_lua.lua,\
	functional/ui/screen.lua,\
	harness.lua,\
	reporter.lua,\
	runner.lua,\
	testutil.lua}"
	mv "$@.tmp" "$@"

# LUA_PATH: `exec_lua` requires test modules in the Nvim under test.
test: $(TEST_DEPS)
	VIMRUNTIME="$(DIR_NVIM_SRC)/runtime" \
	NVIM_LOG_FILE="$(abspath .deps/nvim.log)" \
	LUA_PATH="./?.lua;$(CURDIR)/lua/?.lua;$(CURDIR)/lua/?/init.lua;$(abspath $(TEST_DEPS))/?.lua;" \
		"$(NVIM_PRG)" --clean -l "$(TEST_DEPS)/test/runner.lua" -X"$(abspath .deps/xdg)" -v \
		--helper="$(TEST_DEPS)/test/functional/preload.lua" \
		$(if $(TEST_FILTER),--filter="$(TEST_FILTER)") "$(TEST_FILE)"

.PHONY: all lint style check luacheck style-check style-check-test style-doc luals-check luals-check-test format-fix format-check help-update help-check test

