#!/usr/bin/env bash

set -euo pipefail

# shellcheck source=.github/actions/common.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../common.sh"

# Fail if the version exists or if it's not possible to find out. GHCR denies
# access to packages that don't exist yet. That's safe to accept because the push
# fails as well if the access is really missing.
function check_not_published() {
    local ref=$1
    local output

    if output=$(crane digest "$ref" 2>&1); then
        fail "Image $ref already exists."
    elif ! grep --quiet --ignore-case --extended-regexp \
        'not found|(manifest|name)[ _]unknown|denied' <<< "$output"; then
        fail "Cannot check whether $ref exists: ${output//$'\n'/ }"
    fi
}

function main() {
    local descriptor name version package digest pushed tag

    require_env ARCHIVE REPOSITORY

    tmp_dir=$(mktemp --directory)
    trap 'rm --recursive --force "$tmp_dir"' EXIT

    tar --extract --file "$ARCHIVE" --directory "$tmp_dir"

    descriptor=$(jq '.manifests[0]' "$tmp_dir/index.json")
    name=$(jq --raw-output '.annotations["org.opencontainers.image.title"] // ""' <<< "$descriptor")
    version=$(jq --raw-output '.annotations["org.opencontainers.image.ref.name"] // ""' <<< "$descriptor")
    digest=$(jq --raw-output '.digest' <<< "$descriptor")

    if [[ -z $name || -z $version ]]; then
        fail "No name or version found in $ARCHIVE."
    fi

    # shellcheck disable=SC2153
    package=$(package_name "$REPOSITORY" "$name")

    check_not_published "$package:$version"

    crane push "$tmp_dir" "$package:$version"
    pushed=$(crane digest "$package:$version")

    if [[ $pushed != "$digest" ]]; then
        fail "Published digest $pushed doesn't match the built digest $digest."
    fi

    if [[ ${FLOATING_TAGS:-false} == 'true' && $version != *-* ]]; then
        for tag in latest "${version%%.*}" "${version%.*}"; do
            crane tag "$package:$version" "$tag"
        done
    fi

    msg notice "Published $package:$version"

    set_output name "$package"
    set_output version "$version"
    set_output digest "$digest"
}

if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
    main "$@"
fi
