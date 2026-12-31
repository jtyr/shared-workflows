#!/usr/bin/env bash

set -euo pipefail

# shellcheck source=.github/actions/common.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../common.sh"

INDEX_TYPE='application/vnd.oci.image.index.v1+json'

# Print the path to a blob.
function blob() {
    echo "$layout/blobs/${1/://}"
}

# Print descriptors of the manifests from an extracted archive, including the
# attestations (e.g. SBOM). BuildKit wraps them into an index if there are any.
function list_manifests() {
    local descriptor digest config

    descriptor=$(jq --compact-output '.manifests[0]' "$layout/index.json")
    digest=$(jq --raw-output '.digest' <<< "$descriptor")

    if [[ $(jq --raw-output '.mediaType' <<< "$descriptor") == "$INDEX_TYPE" ]]; then
        jq --compact-output '.manifests[]' "$(blob "$digest")"
    else
        config=$(jq --raw-output '.config.digest' "$(blob "$digest")")
        jq --compact-output --slurpfile config "$(blob "$config")" '{
            mediaType,
            digest,
            size,
            platform: ($config[0] | {architecture, os, variant} | with_entries(select(.value)))
        }' <<< "$descriptor"
    fi
}

# Print annotations created from the labels of an image. Registries show them on
# the page of a multi-platform image as it has no labels itself.
function list_annotations() {
    local digest config

    digest=$(jq --raw-output '.digest' <<< "$1")
    config=$(jq --raw-output '.config.digest' "$(blob "$digest")")
    jq --compact-output '.config.Labels // {} | with_entries(select(
        .key | test("^org\\.opencontainers\\.image\\.(description|licenses|revision|source|title|version)$")
    ))' "$(blob "$config")"
}

function main() {
    local archives archive index digest size annotations
    local manifests=''

    require_env DESTINATION DIRECTORY IMAGE_NAME IMAGE_VERSION

    shopt -s nullglob
    archives=("$DIRECTORY"/*.tar)

    if [[ ${#archives[@]} -eq 0 ]]; then
        fail "No archives found in $DIRECTORY."
    fi

    layout=$(mktemp --directory)
    trap 'rm --recursive --force "$layout"' EXIT

    # Blobs are named by their digest so the archives can share the directory
    for archive in "${archives[@]}"; do
        tar --extract --file "$archive" --directory "$layout"
        manifests+=$(list_manifests)$'\n'
    done

    annotations=$(list_annotations "$(head --lines 1 <<< "$manifests")")
    index=$(
        jq --slurp --compact-output --arg type "$INDEX_TYPE" --argjson annotations "$annotations" \
            '{schemaVersion: 2, mediaType: $type, manifests: ., annotations: $annotations}' \
            <<< "$manifests"
    )
    digest="sha256:$(printf '%s' "$index" | sha256sum | cut --delimiter ' ' --fields 1)"
    size=$(printf '%s' "$index" | wc --bytes)
    printf '%s' "$index" > "$(blob "$digest")"

    jq --null-input --arg type "$INDEX_TYPE" --arg digest "$digest" \
        --argjson size "$size" --arg name "$IMAGE_NAME" --arg version "$IMAGE_VERSION" '{
            schemaVersion: 2,
            mediaType: $type,
            manifests: [{
                mediaType: $type,
                digest: $digest,
                size: $size,
                annotations: {
                    "org.opencontainers.image.ref.name": $version,
                    "org.opencontainers.image.title": $name
                }
            }]
        }' > "$layout/index.json"

    mkdir --parents "$(dirname "$DESTINATION")"
    tar --create --file "$DESTINATION" --directory "$layout" oci-layout index.json blobs

    set_output digest "$digest"
}

if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
    main "$@"
fi
