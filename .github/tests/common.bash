# shellcheck shell=bash

# Use the shared mocked commands instead of the real ones.
function setup_mocks() {
    PATH="$(dirname "${BASH_SOURCE[0]}")/mocks:$PATH"
}

# Print an output written by the tested script.
function get_output() {
    sed --quiet "s/^$1=//p" "$GITHUB_OUTPUT"
}

# Write a blob into an OCI layout and print its digest.
function write_blob() {
    local layout=$1
    local content=$2
    local digest

    digest=$(printf '%s' "$content" | sha256sum | cut --delimiter ' ' --fields 1)
    mkdir --parents "$layout/blobs/sha256"
    printf '%s' "$content" > "$layout/blobs/sha256/$digest"
    echo "sha256:$digest"
}

# Create an OCI archive with an image for the architecture. The image is wrapped
# into an index together with an attestation if the third argument is set. The
# LABELS variable can contain JSON with the labels of the image.
function create_archive() {
    local archive=$1
    local arch=$2
    local attestation=${3:-}
    local layout config manifest digest
    local manifest_type='application/vnd.oci.image.manifest.v1+json'
    local index_type='application/vnd.oci.image.index.v1+json'

    layout=$(mktemp --directory --tmpdir="$BATS_TEST_TMPDIR")
    config=$(write_blob "$layout" "{\"os\": \"linux\", \"architecture\": \"$arch\", \"config\": {\"Labels\": ${LABELS:-null}}}")
    manifest=$(write_blob "$layout" "{\"config\": {\"digest\": \"$config\"}}")
    digest=$manifest

    if [[ -n $attestation ]]; then
        digest=$(write_blob "$layout" "{\"manifests\": [
            {\"mediaType\": \"$manifest_type\", \"digest\": \"$manifest\", \"size\": 1, \"platform\": {\"os\": \"linux\", \"architecture\": \"$arch\"}},
            {\"mediaType\": \"$manifest_type\", \"digest\": \"sha256:$arch\", \"size\": 1, \"platform\": {\"os\": \"unknown\", \"architecture\": \"unknown\"}}
        ]}")
        manifest_type=$index_type
    fi

    echo '{"imageLayoutVersion": "1.0.0"}' > "$layout/oci-layout"
    echo "{\"manifests\": [{\"mediaType\": \"$manifest_type\", \"digest\": \"$digest\", \"size\": 1}]}" \
        > "$layout/index.json"
    tar --create --file "$archive" --directory "$layout" oci-layout index.json blobs
}
