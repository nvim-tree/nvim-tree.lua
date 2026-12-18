#!/usr/bin/env sh

# Nvim func test driver, see test/func/README.md
# exits with number of tests failed
# this will be eventually be shipped as part of the vim runtime https://github.com/neovim/neovim/issues/34592

set -e

if [ ! -d "test/nvt/func" ]; then
	echo "Must be run from nvim-tree root" 1>&2
	exit 1
fi

# define $DIR_NVIM_SRC
. scripts/check-nvim-src.sh

# test instances --listen in $XDG_RUNTIME_DIR when set, otherwise under $TMPDIR which make functionaltest points at the Nvim build
# use a short one when unset e.g. macOS, so that the Nvim source may be anywhere
if [ -z "${XDG_RUNTIME_DIR}" ]; then
	export XDG_RUNTIME_DIR="/tmp/nvt_run.$(id -u)"
	mkdir -p -m 700 "${XDG_RUNTIME_DIR}"
fi
sock_path="${XDG_RUNTIME_DIR}/T999.9999999.9"
if [ "${#sock_path}" -gt 103 ]; then
	cat << EOM 1>&2

Test instance socket path is too long:

  ${sock_path}

is ${#sock_path} chars, unix socket paths are limited to 103 on macOS and 107 on linux.
Tests would fail with "failed to get color map" / "Failed to --listen".

Please set a shorter \$XDG_RUNTIME_DIR

EOM
exit 1
fi

# optional argument of -l
NVT_DIR_LIVE=

# print a path relative to $PWD, OS agnostic
# $1 path
relpath() {
	case "${1}" in
		"${PWD}"/*) printf "%s" "${1#"${PWD}"/}" ;;
		*) printf "%s" "${1}" ;;
	esac
}

usage() {
	echo "Usage: ${0} [-a] [-h] [-t <file or dir>] [-l [<data dir>]]"
	echo
	echo "    OPTION:"
	echo "        -a  Execute all tests"
	echo "        -t  Executes single test file or all under directory, passed as TEST_FILE to Nvim make functionaltest"
	echo "        -l  Live environment, optionally using a data directory"
	echo "        -h  Show this help"
}

# before all tests: check for release build type and make Nvim if necessary
setup() {
	# CMAKE_BUILD_TYPE is only applied when the Nvim build is first configured
	if [ -f "${DIR_NVIM_SRC}/build/CMakeCache.txt" ] && ! grep -q "^CMAKE_BUILD_TYPE:STRING=Release$" "${DIR_NVIM_SRC}/build/CMakeCache.txt"; then
		printf "\nNvim build is not Release, tests will be slower. To rebuild as Release: rm -rf %s/build\n\n" "${DIR_NVIM_SRC}" 1>&2
	fi

	# build Nvim only if needed
	if [ ! -f "${DIR_NVIM_SRC}/build/bin/nvim" ]; then
		cd "${DIR_NVIM_SRC}"
		make CMAKE_BUILD_TYPE=Release
		cd -
	fi
}

# start a live Nvim session for generating test data
# nvim startup loosely copied from testnvim.lua
# $1: optional $NVT_DIR_LIVE
live() {
	# TODO dev-test-plugin make this work

	if [ -n "${1}" ]; then
		rel="$(relpath "${1}")"
		if [ ! -d "${rel}" ]; then
			printf "%s inexistent\n" "${1}" 1>&2
			exit 1
		fi
		export NVT_DIR_LIVE="${rel}"
	fi

	setup

	export VIMRUNTIME="${DIR_NVIM_SRC}/runtime"

	"${DIR_NVIM_SRC}/build/bin/nvim" \
		--clean \
		--noplugin \
		-u "test/nvt/func/init_live.lua" \
		-i NONE \
		--cmd "set shortmess+=IS background=light noswapfile noautoindent startofline laststatus=1 undodir=. directory=. viewdir=. backupdir=. belloff= wildoptions-=pum joinspaces noshowcmd noruler nomore redrawdebug=invalid shada=!,'100,<50,s10,h statusline=%<%f\ %{%nvim_eval_statusline('%h%w%m%r',\ {'maxwidth':\ 30}).width\ >\ 0\ ?\ '%h%w%m%r\ '\ :\ ''%}%=%{%\ &showcmdloc\ ==\ 'statusline'\ ?\ '%-10.S\ '\ :\ ''\ %}%{%\ exists('b:keymap_name')\ ?\ '<'..b:keymap_name..'>\ '\ :\ ''\ %}%{%\ &ruler\ ?\ (\ &rulerformat\ ==\ ''\ ?\ '%-14.(%l,%c%V%)\ %P'\ :\ &rulerformat\ )\ :\ ''\ %}" \
		--cmd "comclear | mapclear | mapclear!" \
		--cmd "set packpath^=${NVT_FUNC_PACKPATH}" \
		--cmd "lua dofile('${VIMRUNTIME}/colors/vim.lua')" \
		--cmd "packadd nvim-tree.lua"

		# TODO dev-test-plugin some teardown might be necessary
}

# execute a functional test as per :help dev-test-plugin
# $1: TEST_FILE relative path
functionaltest() {
	setup

	TEST_FILE="$(relpath "${1}")"
	if [ ! -f "${TEST_FILE}" ] && [ ! -d "${TEST_FILE}" ]; then
		printf "%s inexistent\n" "${1}" 1>&2
		exit 1
	fi

	# applies to runner and instances
	LUA_PATH="${PWD}/lua/?.lua;${PWD}/lua/?/init.lua;" # nvim-tree sources
	LUA_PATH="${LUA_PATH};${DIR_NVIM_SRC}/?.lua;"      # Nvim sources
	LUA_PATH="${LUA_PATH};./?.lua;"                    # cwd for tests executing lua
	export LUA_PATH

	export VIMRUNTIME="${DIR_NVIM_SRC}/runtime"

	# only used when CMAKE_BUILD_TYPE=Debug
	export NVIM_LOG_FILE="/tmp/nvt_test.runner.log"

	# do not enable any profiling, it is Nvim CI specific
	unset GITHUB_ACTIONS

	# TODO dev-test-plugin plugin_test.mk: what is -X"$(abspath .deps/xdg)" for?

	"${DIR_NVIM_SRC}/build/bin/nvim" \
		--clean  \
		-l "${DIR_NVIM_SRC}/test/runner.lua" \
		--helper="${DIR_NVIM_SRC}/test/functional/preload.lua" \
		"${TEST_FILE}"
}

if [ ${#} -lt 1 ]; then
	usage >&2
	exit 1
fi
while getopts "ahlt:" o; do
	case "${o}" in
		a)
			functionaltest "test/nvt/func"
			;;
		h)
			usage
			exit 0
			;;
		l)
			shift
			live "${1}"
			;;
		t)
			functionaltest "${OPTARG}"
			;;
		*)
			usage >&2
			exit 1
			;;
	esac
done
