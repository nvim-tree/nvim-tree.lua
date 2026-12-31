#!/usr/bin/env sh

# TODO ci revamp: this might be a two liner in the makefile

# Execute checks exactly as per LSP for lua, scripts and test

set -e

if [ ! -f "scripts/luals-check.sh" ]; then
	echo "Must be run from nvim-tree root" 1>&2
	exit 1
fi

# TODO ci revamp: decide on what to do about DIR_NVIM_SRC vs VIMRUNTIME
. scripts/check-nvim-src.sh
export VIMRUNTIME="${DIR_NVIM_SRC}/runtime"

# lua-language-server always writes to stdout and returns 0
# the sed program always prints all lines, however returns 1 if the pattern is not found
lua-language-server \
	--check="." \
	--checklevel=Information \
	| sed '/Diagnosis completed, no problems found/h; ${p;x;/./Q0;Q1}'
