all: lint style check

#
# mandatory checks
#

lint:
	luacheck lua test scripts --codes --quiet --exclude-files "**/_meta/**" "deps/**"

style:
	CodeFormat check --workspace . --config .editorconfig --ignores-file ".gitignore" --diagnosis-as-error
	scripts/doc-comments.sh

check:
	# lls always returns 0 hence we must grep for the success message
	. scripts/check-nvim-src.sh && \
		lua-language-server --check="." \
		| tee >(cat >&2) \
		| grep --quiet "Diagnosis completed, no problems found"

#
# utility
#
style-fix:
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

.PHONY: all lint style check style-fix help-update help-check

