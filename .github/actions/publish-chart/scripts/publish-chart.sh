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
    local packages chart name version package output digest

    require_env DIRECTORY REPOSITORY

    shopt -s nullglob
    packages=("$DIRECTORY"/*.tgz)

    if [[ ${#packages[@]} -ne 1 ]]; then
        fail "Expected one package in $DIRECTORY, found ${#packages[@]}."
    fi

    chart=$(helm show chart "${packages[0]}")
    name=$(yq '.name' <<< "$chart")
    version=$(yq '.version' <<< "$chart")
    # shellcheck disable=SC2153
    package=$(package_name "$REPOSITORY" "$name")

    check_not_published "$package" "$version"

    # Helm adds the name of the chart to the target
    output=$(helm push "${packages[0]}" "oci://${package%/*}" 2>&1) || fail "Push failed: $output"
    echo "$output"
    digest=$(grep --only-matching --extended-regexp 'sha256:[a-f0-9]{64}' <<< "$output" | head --lines 1)

    msg notice "Published $package:$version"

    set_output name "$package"
    set_output version "$version"
    set_output digest "$digest"
}

if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
    main "$@"
fi
