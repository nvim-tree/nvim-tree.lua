all: lint format check

#
# mandatory checks
#

lint:
	luacheck lua test scripts --codes --quiet --exclude-files "**/_meta/**" "deps/**"

format:
	CodeFormat check --workspace lua --config .editorconfig --ignores 'deps/**' --diagnosis-as-error
	CodeFormat check --workspace test --config .editorconfig --ignores 'deps/**' --diagnosis-as-error
	CodeFormat check --workspace scripts --config .editorconfig --ignores 'deps/**' --diagnosis-as-error
	scripts/doc-comments.sh

check:
	scripts/luals-check.sh

#
# utility
#
format-fix:
	# TODO ci revamp: need to restrict this; need a better mechanism
	CodeFormat format --workspace . --config .editorconfig --ignores 'deps/**'

help-update:
	scripts/vimdoc.sh doc
	scripts/help-defaults.sh

#
# CI checks
#
help-check: help-update
	git diff --exit-code doc/nvim-tree-lua.txt

.PHONY: all lint format check format-fix help-update help-check

