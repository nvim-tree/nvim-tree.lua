#!/usr/bin/env sh

# Nvim func test driver, see test/func/README.md and :help dev-test-plugin

set -e

if [ ! -d "test/nvt/func" ]; then
	echo "Must be run from nvim-tree root" 1>&2
	exit 1
fi

# $RC from tests/live, returned after teardown
rc=0

# define $DIR_NVIM_SRC
. scripts/check-nvim-src.sh

# test instances --listen in $XDG_RUNTIME_DIR when set, otherwise under $TMPDIR which may be defaulted to a long directory
# use a short $XDG_RUNTIME_DIR when unset e.g. macOS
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

	# fatal
	exit 1
fi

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
	echo "        -t  Executes single test file or all under directory"
	echo "        -l  Live environment, optionally using a data directory"
	echo "        -h  Show this help"
}

# before all tests: check for release build type, build Nvim, set common environment variables
setup() {
	teardown

	# CMAKE_BUILD_TYPE is only applied when the Nvim build is first configured
	if [ -f "${DIR_NVIM_SRC}/build/CMakeCache.txt" ] && ! grep -q "^CMAKE_BUILD_TYPE:STRING=Release$" "${DIR_NVIM_SRC}/build/CMakeCache.txt"; then
		printf "\nNvim build is not Release, tests will be slower. To rebuild as Release: rm -rf %s/build\n\n" "${DIR_NVIM_SRC}" 1>&2
	fi

	# (re)build Nvim
	make -C "${DIR_NVIM_SRC}" CMAKE_BUILD_TYPE=Release

	export VIMRUNTIME="${DIR_NVIM_SRC}/runtime"
	export NVIM_PRG="${DIR_NVIM_SRC}/build/bin/nvim"

	# Nvim sources and luajit defaults
	export LUA_PATH="${DIR_NVIM_SRC}/?.lua;;"

	# only used when CMAKE_BUILD_TYPE=Debug
	export NVIM_LOG_FILE="/tmp/nvt_test.runner.log"

	# there is no means of detecting nvim version within the busted runner
	if "${NVIM_PRG}" -v | grep -q "^NVIM v0\.11\."; then
		export NVIM_011="true"
	fi
}

# cleanup on successful execution or before setup
teardown() {
	if [ ${rc} = 0 ]; then
		rm -rf "/tmp/nvt_func"
		rm -rf "/tmp/nvt_func_xdg"
		rm -f "/tmp/nvt_test.runner.log"
	fi
}

# start a live Nvim session for generating test data
# nvim startup loosely copied from testnvim.lua
# $1: optional -l data directory
live() {
	setup

	if [ -n "${1}" ]; then
		rel="$(relpath "${1}")"
		if [ ! -d "${rel}" ]; then
			printf "%s inexistent\n" "${1}" 1>&2
			exit 1
		fi
		export NVT_DIR_LIVE="${rel}"
	fi

	"${NVIM_PRG}" \
		--clean \
		--noplugin \
		-u "test/nvt/func/init_live.lua" \
		-i NONE \
		--cmd "set shortmess+=IS background=light noswapfile noautoindent startofline laststatus=1 undodir=. directory=. viewdir=. backupdir=. belloff= wildoptions-=pum joinspaces noshowcmd noruler nomore redrawdebug=invalid shada=!,'100,<50,s10,h statusline=%<%f\ %{%nvim_eval_statusline('%h%w%m%r',\ {'maxwidth':\ 30}).width\ >\ 0\ ?\ '%h%w%m%r\ '\ :\ ''%}%=%{%\ &showcmdloc\ ==\ 'statusline'\ ?\ '%-10.S\ '\ :\ ''\ %}%{%\ exists('b:keymap_name')\ ?\ '<'..b:keymap_name..'>\ '\ :\ ''\ %}%{%\ &ruler\ ?\ &rulerformat\ :\ ''\ %} rulerformat=%18(%l,%c%V%=%P%)" \
		--cmd "comclear | mapclear | mapclear!" \
		--cmd "lua dofile('${VIMRUNTIME}/colors/vim.lua')" \
		|| rc=$?

	teardown
}

# execute a functional test
# <= 0.11: invoke busted
# >= 0.12: :help dev-test-plugin
# $1: TEST_FILE relative path
functionaltest() {
	setup

	TEST_FILE="$(relpath "${1}")"
	if [ ! -f "${TEST_FILE}" ] && [ ! -d "${TEST_FILE}" ]; then
		printf "%s inexistent\n" "${1}" 1>&2
		exit 1
	fi

	# do not enable any profiling, it is Nvim CI specific
	unset GITHUB_ACTIONS

	# don't use the user's home
	# we can't use the -X runner option as it's not present in 0.12
	export XDG_CACHE_HOME="/tmp/nvt_func_xdg/cache"
	export XDG_CONFIG_HOME="/tmp/nvt_func_xdg/config"
	export XDG_DATA_HOME="/tmp/nvt_func_xdg/data"
	export XDG_STATE_HOME="/tmp/nvt_func_xdg/state"

	if [ -n "${NVIM_011}" ]; then
		# need to source busted first
		cmake --build "${DIR_NVIM_SRC}/build" --target lua_dev_deps

		# <= 0.11 sourced from raw runner command line; run make functionaltest and look for the process with "test.busted"
		"${NVIM_PRG}" \
			-ll "${DIR_NVIM_SRC}/test/lua_runner.lua" \
			"${DIR_NVIM_SRC}/build/usr" \
			busted -v \
			-o test.busted.outputHandlers.nvim \
			--lazy \
			--helper="${PWD}/test/nvt/func/helper.lua" \
			--lpath="${DIR_NVIM_SRC}/build/?.lua" \
			--lpath="${DIR_NVIM_SRC}/src/?.lua" \
			--lpath="${DIR_NVIM_SRC}/runtime/lua/?.lua" \
			--lpath="?.lua" \
			"${TEST_FILE}" \
			|| rc=$?

	else
		# >= 0.12 as per :help dev-test-plugin
		"${NVIM_PRG}" \
			--clean  \
			-l "${DIR_NVIM_SRC}/test/runner.lua" \
			--helper="${PWD}/test/nvt/func/helper.lua" \
			"${TEST_FILE}" \
			|| rc=$?
	fi

	teardown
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

exit "${rc}"
