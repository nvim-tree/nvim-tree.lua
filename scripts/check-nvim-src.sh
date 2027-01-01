#!/usr/bin/env sh

# common script to check the availability of neovim source
# - NOP if $DIR_NVIM_SRC is defined
# - sets $DIR_NVIM_SRC to deps/neovim-stable if present
# - otherwise prompts with instructions 
# exports $DIR_NVIM_SRC and $VIMRUNTIME - script must be sourced

DIR_NVIM_SRC_DEF="deps/neovim-stable"

if [ -z "${DIR_NVIM_SRC}" ] && [ -d "${DIR_NVIM_SRC_DEF}" ]; then
	export DIR_NVIM_SRC="${DIR_NVIM_SRC_DEF}"
fi

if [ ! -d "${DIR_NVIM_SRC}" ]; then
	cat << EOM

Nvim stable source is required to run ${0}

Unavailable: ${DIR_NVIM_SRC_DEF} or \$DIR_NVIM_SRC=${DIR_NVIM_SRC}

Please:
  git clone --depth 1 --branch stable https://github.com/neovim/neovim ${DIR_NVIM_SRC_DEF}
	or use your own e.g.
  export DIR_NVIM_SRC="\${HOME}/src/neovim"

EOM
exit 1
fi

if [ ! -f "${DIR_NVIM_SRC}/Makefile" ]; then
	cat << EOM

\$DIR_NVIM_SRC=${DIR_NVIM_SRC} is not a complete Nvim source, Makefile is missing

It may have been partially removed, e.g. by a periodic cleanup of /tmp. Please remove it and fetch it again.

EOM
exit 1
fi

export DIR_NVIM_SRC="$(cd "${DIR_NVIM_SRC}" && pwd -P)"
export VIMRUNTIME="${DIR_NVIM_SRC}/runtime"
