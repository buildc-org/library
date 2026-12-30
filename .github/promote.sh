#!/bin/bash
set -euo pipefail

: "${ACTOR:?promote: ACTOR is unset}"
: "${TOKEN:?promote: TOKEN is unset}"
: "${IDENTITY:?promote: IDENTITY is unset}"
: "${ISSUER:?promote: ISSUER is unset}"

repo="$1"
release="$2"
prefix="$3"
creds="${ACTOR}:${TOKEN}"

skopeo list-tags --creds "$creds" "docker://${repo}" > tags.json
tags="$(jq -r --arg prefix "$prefix" '.Tags[]
    | select(startswith($prefix))
    | select(.[($prefix | length):] | test("^[0-9]{8}T[0-9]{6}Z-[0-9a-f]{12}$"))' tags.json \
    | sort -r)"
printf '%s' "$TOKEN" | cosign login ghcr.io -u "$ACTOR" --password-stdin
delay=$((7 * 24 * 60 * 60))
if [ "${RELEASE_NOW:-false}" = "true" ]; then
    delay=0
fi
released_digest=""
if jq -e --arg tag "$release" '.Tags | index($tag)' tags.json > /dev/null; then
    released_digest="$(skopeo inspect --creds "$creds" --format '{{.Digest}}' "docker://${repo}:${release}")"
fi
now="$(date -u +%s)"
for pending in $tags; do
    digest="$(skopeo inspect --creds "$creds" --format '{{.Digest}}' "docker://${repo}:${pending}")"
    if [ "$digest" = "$released_digest" ]; then
        echo "::notice::${repo}:${release} already holds ${pending}. No newer signed build has reached the release delay. Nothing was released."
        exit 0
    fi
    # The release delay counts from the push time that the pending tag carries.
    # The build sets the image's own creation date and can set it to any time.
    stamp="${pending%-*}"
    stamp="${stamp##*-}"
    created="${stamp:0:4}-${stamp:4:2}-${stamp:6:2}T${stamp:9:2}:${stamp:11:2}:${stamp:13:2}Z"
    age=$((now - $(date -u -d "$created" +%s)))
    [ "$age" -ge "$delay" ] || continue
    if ! cosign verify --certificate-identity "$IDENTITY" --certificate-oidc-issuer "$ISSUER" \
        "${repo}@${digest}" > /dev/null; then
        echo "::warning::Skipped ${repo}@${digest} from ${pending} because cosign could not verify a signature from ${IDENTITY}."
        continue
    fi
    skopeo copy --all --src-creds "$creds" --dest-creds "$creds" \
        "docker://${repo}@${digest}" "docker://${repo}:${release}"
    echo "::notice::Promoted ${pending} to ${repo}:${release}. ${pending} was pushed ${age} seconds ago."
    exit 0
done
echo "::notice::No signed build of ${repo} has reached the release delay. Nothing was released."
