#!/usr/bin/env sh

# Executes a lua-language-server check with the same configuration as LSP
# Prompts for Nvim source if needed

set -e

# define $DIR_NVIM_SRC and $VIMRUNTIME
. scripts/check-nvim-src.sh

# uses .luarc.json
lua-language-server --check="." 2>&1 | tee luals-check.log

# does not set RC on failure hence we examine the output
grep --quiet "Diagnosis completed, no problems found" luals-check.log

