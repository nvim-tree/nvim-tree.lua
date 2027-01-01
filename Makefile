all: lint style check

#
# quality
#
lint:
	luacheck lua test scripts plugin --codes --quiet --exclude-files "**/_meta/**" "deps/**"

style:
	CodeFormat check --workspace . --config .editorconfig --ignores-file ".gitignore" --diagnosis-as-error
	scripts/doc-comments.sh

# lls always returns 0; sed program prints all lines, returning 1 on pattern not found
check:
	find . -type f -iname '*lua'
	. scripts/check-nvim-src.sh && \
		lua-language-server --check="." 2>&1 \
		| sed '/Diagnosis completed, no problems found/h; $${p;x;/./Q0;Q1}'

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

.PHONY: all lint style check style-fix help-update help-check

