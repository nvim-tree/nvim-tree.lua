#!/usr/bin/env sh

# Wrapper around Nvim make doc target:
#
# Generates doc/nvim-tree-lua.txt 
# Uses nvim-tree sources defined in scripts/vimdoc_config.lua
# Shims above into src/gen/gen_vimdoc.lua, replacing Nvim's config.
#
# There are some hardcoded expectations which we work around as commented.

set -e

if [ $# -ne 1 ] || [ "${1}" != "doc" ]; then
	echo "usage: ${0} <doc>" 1>&2
	exit 1
fi

if [ ! -d "lua/nvim-tree" ]; then
	echo "Must be run from nvim-tree root" 1>&2
	exit 1
fi

# define $DIR_NVIM_SRC
. scripts/check-nvim-src.sh

cleanup() {
	# remove source link
	rm -fv "${DIR_NVIM_SRC}/runtime/lua/nvim_tree"

	# remove our config
	rm -fv "${DIR_NVIM_SRC}/src/gen/vimdoc_config.lua"
	rm -fv "${DIR_NVIM_SRC}/runtime/lua/placeholder.lua"

	# remove generated help
	rm -fv "${DIR_NVIM_SRC}/runtime/doc/nvim-tree-lua.txt"

	# revert generator if present
	if [ -f "${DIR_NVIM_SRC}/src/gen/gen_vimdoc.lua.org" ]; then
		mv -v "${DIR_NVIM_SRC}/src/gen/gen_vimdoc.lua.org" "${DIR_NVIM_SRC}/src/gen/gen_vimdoc.lua"
	fi
}

# clean up any previous failed runs
cleanup

# runtime/doc is hardcoded, copy the help in
cp -v "doc/nvim-tree-lua.txt" "${DIR_NVIM_SRC}/runtime/doc"

# setup doc generation
if [ "${1}" = "doc" ]; then
	# runtime/lua is available, link our sources in there
	# gen_vimdoc.lua doesn't like dashes in lua module names
	#   -> use nvim_tree instead of nvim-tree
	ln -sv "${PWD}/lua/nvim-tree" "${DIR_NVIM_SRC}/runtime/lua/nvim_tree"

	# modify gen_vimdoc.lua to use our config, backing up original
	cp "${DIR_NVIM_SRC}/src/gen/gen_vimdoc.lua" "${DIR_NVIM_SRC}/src/gen/gen_vimdoc.lua.org"
	sed -i -E '

	# use our config
	s/spairs\(config\)/spairs\(require("gen.vimdoc_config") --[[injected by nvim-tree]]\)/g ;

	# remove the name linter
	s/(^run\(\)$)/\n--injected by nvim-tree\nlint.lint_names = function\(\)\nend\n\n\1 --/g

	' "${DIR_NVIM_SRC}/src/gen/gen_vimdoc.lua"

	# leave a generic placeholder to bridge between nvim.gen_vimdoc.Config
	echo "---@brief placeholder" > "${DIR_NVIM_SRC}/runtime/lua/placeholder.lua"

	# copy our config
	cp -v "scripts/vimdoc_config.lua" "${DIR_NVIM_SRC}/src/gen"
fi

# Nvim doc target will generate our help
make -C "${DIR_NVIM_SRC}" CMAKE_BUILD_TYPE=Release doc


# copy the generated help out
cp -v "${DIR_NVIM_SRC}/runtime/doc/nvim-tree-lua.txt" "doc"

# cleanup as everything succeeded
cleanup
