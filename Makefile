quality: check lint style

#
# quality
#
check:
	scripts/luals-check.sh

lint:
	luacheck . --codes --quiet --exclude-files "**/_meta/**" "deps/**" ".github/**"

style:
	CodeFormat check --workspace . --config .editorconfig --ignores-file ".gitignore" --diagnosis-as-error
	scripts/doc-comments.sh

#
# testing
#
test: functionaltest

functionaltest:
	scripts/functionaltest.sh -a

#
# utility
#
style-fix:
	CodeFormat format --workspace . --config .editorconfig --ignores-file ".gitignore"
	scripts/doc-comments.sh -f

help-update:
	scripts/vimdoc.sh doc
	scripts/help-defaults.sh

#
# additional checks
#
help-check: help-update
	git diff --exit-code doc/nvim-tree-lua.txt

.PHONY: quality check lint style test functionaltest style-fix help-update help-check

