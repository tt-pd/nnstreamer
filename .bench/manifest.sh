#!/usr/bin/env bash
# content + metadata manifest of all given roots
for r in "$@"; do (cd "$r" && find . -type f -print0 | sort -z | xargs -0 sha256sum; find . -type f -printf '%p %m %s\n' | sort); done | sha256sum
