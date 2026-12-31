all: lint format check

#
# mandatory checks
#

lint:
	luacheck lua test scripts --codes --quiet --exclude-files "**/_meta/**" "deps/**"

format:
	CodeFormat check --workspace . --config .editorconfig --ignores-file ".gitignore" --diagnosis-as-error
	scripts/doc-comments.sh

check:
	scripts/luals-check.sh

#
# utility
#
format-fix:
	CodeFormat format --workspace . --config .editorconfig --ignores-file ".gitignore"

help-update:
	scripts/vimdoc.sh doc
	scripts/help-defaults.sh

#
# CI checks
#
# TODO ci revamp: this is rebuilding from the cache, as it is cached before build
help-check: help-update
	git diff --exit-code doc/nvim-tree-lua.txt

.PHONY: all lint format check format-fix help-update help-check

