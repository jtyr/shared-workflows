#!/usr/bin/env bash

set -euo pipefail

# shellcheck source=.github/actions/common.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../common.sh"

# Print the runner which builds the platform natively.
function runner() {
    case $1 in
        linux/amd64) echo 'ubuntu-latest' ;;
        linux/arm64) echo 'ubuntu-24.04-arm' ;;
        *) fail "Unsupported platform $1." ;;
    esac
}

function main() {
    local name version platforms platform runner
    local builds='[]'

    require_env IMAGE_PATH

    if [[ ! -f $IMAGE_PATH/Dockerfile ]]; then
        fail "No Dockerfile found in $IMAGE_PATH."
    fi

    name=$(basename "$(realpath "$IMAGE_PATH")")
    version=${IMAGE_VERSION:-}

    if [[ -z $version ]]; then
        if [[ ! -f $IMAGE_PATH/.version ]]; then
            fail "No .version file found in $IMAGE_PATH."
        fi

        version=$(< "$IMAGE_PATH/.version")
    fi

    if [[ ! $name =~ ^[a-z0-9]+([._-]+[a-z0-9]+)*$ ]]; then
        fail "Directory name $name is not a valid image name."
    elif [[ ! $version =~ ^[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.-]+)?$ ]]; then
        fail "Version '$version' of $name is not valid."
    fi

    platforms=${PLATFORMS:-}

    if [[ -f $IMAGE_PATH/.platforms ]]; then
        platforms=$(< "$IMAGE_PATH/.platforms")
    fi

    for platform in ${platforms//,/ }; do
        runner=$(runner "$platform")
        builds=$(
            jq --compact-output --arg platform "$platform" --arg runner "$runner" \
                '. + [{platform: $platform, arch: ($platform | split("/")[1]), runner: $runner}]' \
                <<< "$builds"
        )
    done

    if [[ $builds == '[]' ]]; then
        fail "No platforms defined for $IMAGE_PATH."
    fi

    set_output name "$name"
    set_output version "$version"
    set_output builds "$builds"
}

if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
    main "$@"
fi
