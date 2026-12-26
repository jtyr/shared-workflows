#!/usr/bin/env bash

set -euo pipefail

# shellcheck source=.github/actions/common.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../common.sh"

# Fail if the version exists or if it's not possible to find out. GHCR denies
# access to packages that don't exist yet. That's safe to accept because the push
# fails as well if the access is really missing.
function check_not_published() {
    local ref=$1
    local version=$2
    local output

    if output=$(helm show chart "oci://$ref" --version "$version" 2>&1); then
        fail "Version $version of $ref already exists."
    elif ! grep --quiet --ignore-case --extended-regexp \
        'not found|(manifest|name) unknown|denied' <<< "$output"; then
        fail "Cannot check whether $ref $version exists: ${output//$'\n'/ }"
    fi
}

function main() {
    local packages chart name version repository output digest

    require_env DIRECTORY REPOSITORY

    shopt -s nullglob
    packages=("$DIRECTORY"/*.tgz)

    if [[ ${#packages[@]} -ne 1 ]]; then
        fail "Expected one package in $DIRECTORY, found ${#packages[@]}."
    fi

    # OCI repository names must be lowercase
    # shellcheck disable=SC2153
    repository=${REPOSITORY,,}
    chart=$(helm show chart "${packages[0]}")
    name=$(yq '.name' <<< "$chart")
    version=$(yq '.version' <<< "$chart")

    check_not_published "$repository/$name" "$version"

    output=$(helm push "${packages[0]}" "oci://$repository" 2>&1) || fail "Push failed: $output"
    echo "$output"
    digest=$(grep --only-matching --extended-regexp 'sha256:[a-f0-9]{64}' <<< "$output" | head --lines 1)

    msg notice "Published $repository/$name:$version"

    set_output name "$repository/$name"
    set_output version "$version"
    set_output digest "$digest"
}

if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
    main "$@"
fi
