#!/bin/bash
# Usage: hardening-set.sh <base image>
# Prints the components of the hardening-ci leg on the base image, each after the components it requires.
set -euo pipefail

: "${HARDENING:?hardening-set: HARDENING is unset}"

read -ra named <<< "$HARDENING"
{
    printf '%s\n' "${named[@]}"
    find components/compliance -mindepth 2 -name component.kdl -printf '%h\n' | sed 's|^components/||'
} | sort -u | xargs -r python3 .github/closure.py "$1"
