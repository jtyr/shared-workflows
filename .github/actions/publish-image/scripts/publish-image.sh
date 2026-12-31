#!/usr/bin/env bash

set -euo pipefail

# shellcheck source=.github/actions/common.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../common.sh"

# Return whether the image must be pushed. The same image can be already there if
# a failed publishing is run again. Fail if the version contains another image or
# if it's not possible to find out. GHCR denies access to packages that don't
# exist yet. That's safe to accept because the push fails as well if the access
# is really missing.
function needs_push() {
    local ref=$1
    local digest=$2
    local output

    if output=$(crane digest "$ref" 2>&1); then
        if [[ $output != "$digest" ]]; then
            fail "Image $ref already exists."
        fi

        return 1
    elif ! grep --quiet --ignore-case --extended-regexp \
        'not found|(manifest|name)[ _]unknown|denied' <<< "$output"; then
        fail "Cannot check whether $ref exists: ${output//$'\n'/ }"
    fi
}

# Wait until the pushed image can be read. GHCR can return "not found" for a while
# after the push, especially for a tag which was read before.
function wait_for_image() {
    local ref=$1
    local attempt

    for ((attempt = 1; attempt <= 30; attempt++)); do
        if crane digest "$ref" > /dev/null 2>&1; then
            return
        fi

        sleep "${RETRY_DELAY:-10}"
    done

    fail "Published image $ref is not available."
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

    if needs_push "$package:$version" "$digest"; then
        # Prints the image with the digest
        pushed=$(crane push "$tmp_dir" "$package:$version")

        if [[ ${pushed##*@} != "$digest" ]]; then
            fail "Published digest ${pushed##*@} doesn't match the built digest $digest."
        fi
    fi

    wait_for_image "$package@$digest"

    if [[ ${FLOATING_TAGS:-false} == 'true' && $version != *-* ]]; then
        for tag in latest "${version%%.*}" "${version%.*}"; do
            crane tag "$package@$digest" "$tag"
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
