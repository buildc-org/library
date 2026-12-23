#!/bin/bash
# Usage: plugin-images.sh [<plugin folder>...]
# Prints the image of each named plugin folder as a JSON list.
# Without a folder it lists every plugin folder that builds an image.
set -euo pipefail

: "${REGISTRY:?plugin-images: REGISTRY is unset}"

run_field() {
    awk -v key="$2" '/^run \{/{r=1} r&&/^\}/{r=0} r&&$1==key{gsub(/"/,"",$2);print $2}' "$1/plugin.kdl"
}

if [ "$#" -eq 0 ]; then
    mapfile -t dirs < <(find plugins -name image.kdl -printf '%h\n' | sort)
else
    dirs=("$@")
fi

images='[]'
for dir in ${dirs[@]+"${dirs[@]}"}; do
    ref="$(run_field "$dir" image)"
    repo="${ref%:*}"
    tag="${ref##*:}"
    name="${repo##*/}"
    # The publish workflow pushes to the registry path and promotes by tag.
    # A reference without both cannot be released.
    if [ "$repo" != "${REGISTRY}/${name}" ] || [ "$tag" = "$ref" ]; then
        echo "::error file=${dir}/plugin.kdl::run image ${ref} is not ${REGISTRY}/<name>:<tag>"
        exit 1
    fi
    entry="$(run_field "$dir" exec)"
    images="$(jq -c --arg dir "$dir" --arg name "$name" --arg tag "$tag" --arg entry "$entry" \
        '. + [{dir: $dir, name: $name, tag: $tag, entry: $entry}]' <<< "$images")"
done
echo "$images"
