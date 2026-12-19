#!/usr/bin/env sh

if [ "$(basename "${1}")" = "f 1" ]; then
	rm "${1}"
	exit 0
else
	printf "%s" "synthetic trash failure" >&2
	exit 1
fi
