#!/usr/bin/env bash

src="lua test scripts plugin"

# fix
if [ "${1}" = "-f" ]; then
	for s in ${src}; do
		find "${s}" -iname '*.lua' -exec sed -i -E 's/^--- @/---@/g' {} \;
	done
	exit
fi

# find
out=$(
	for s in ${src}; do
		grep -nr "^--- @" "${s}"
	done
)

if [ "$out" ]; then
	last_file=""
	while read -r line; do
		file="$(echo "$line" | cut -d: -f1)"
		if [[ "$file" != "$last_file" ]]; then
			echo "$file:" >&2
			last_file="$file"
		fi
		echo "$line" | awk -F: '{ printf("  line %s: %s\n", $2, $3) }' >&2
	done <<< "$out"
	printf "\nAnnotated comments should start with '---@'\n" >&2
	exit 1
fi
