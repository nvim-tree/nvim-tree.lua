#!/usr/bin/env bash

# TODO ci revamp: add a fix option
# TODO ci revamp: add scripts and test
# out=$(grep -nr "^--- @" lua test scripts)
out=$(grep -nr "^--- @" lua)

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
	printf "Comments should start with '---@'\n" >&2
	exit 1
fi
