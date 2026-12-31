#!/usr/bin/env bats

function setup() {
    load '../../../tests/common'

    SCRIPT="$BATS_TEST_DIRNAME/../scripts/assemble-image.sh"

    export GITHUB_OUTPUT="$BATS_TEST_TMPDIR/output"
    export DIRECTORY="$BATS_TEST_TMPDIR/archives"
    export DESTINATION="$BATS_TEST_TMPDIR/out/foo.tar"
    export IMAGE_NAME='foo'
    export IMAGE_VERSION='0.1.0'
    unset GITHUB_ACTIONS

    mkdir "$DIRECTORY" "$BATS_TEST_TMPDIR/result"
}

# Print the index of the assembled image.
function get_index() {
    local digest

    tar --extract --file "$DESTINATION" --directory "$BATS_TEST_TMPDIR/result"
    digest=$(jq --raw-output '.manifests[0].digest' "$BATS_TEST_TMPDIR/result/index.json")
    cat "$BATS_TEST_TMPDIR/result/blobs/${digest/://}"
}

@test 'fails without any archive' {
    run "$SCRIPT"

    [[ $status -eq 1 ]]
    [[ $output == *'No archives'* ]]
}

@test 'combines platforms' {
    create_archive "$DIRECTORY/amd64.tar" amd64
    create_archive "$DIRECTORY/arm64.tar" arm64

    run "$SCRIPT"

    [[ $status -eq 0 ]]
    [[ $(get_index | jq --compact-output '[.manifests[].platform.architecture]') == '["amd64","arm64"]' ]]
}

@test 'keeps attestations' {
    create_archive "$DIRECTORY/amd64.tar" amd64 attestation
    create_archive "$DIRECTORY/arm64.tar" arm64 attestation

    run "$SCRIPT"

    [[ $status -eq 0 ]]
    [[ $(get_index | jq --compact-output '[.manifests[].platform.architecture]') == \
        '["amd64","unknown","arm64","unknown"]' ]]
}

@test 'stores the name, the version and a valid digest and size' {
    create_archive "$DIRECTORY/arm64.tar" arm64

    run "$SCRIPT"

    [[ $status -eq 0 ]]
    [[ "sha256:$(get_index | sha256sum | cut --delimiter ' ' --fields 1)" == $(get_output digest) ]]

    descriptor=$(jq '.manifests[0]' "$BATS_TEST_TMPDIR/result/index.json")
    [[ $(jq --raw-output '.digest' <<< "$descriptor") == $(get_output digest) ]]
    [[ $(jq '.size' <<< "$descriptor") -eq $(get_index | wc --bytes) ]]
    [[ $(jq --raw-output '.annotations["org.opencontainers.image.title"]' <<< "$descriptor") == 'foo' ]]
    [[ $(jq --raw-output '.annotations["org.opencontainers.image.ref.name"]' <<< "$descriptor") == '0.1.0' ]]
}

@test 'uses only descriptive labels as annotations' {
    LABELS='{"org.opencontainers.image.description": "Příklad", "org.opencontainers.image.ref.name": "x", "foo": "bar"}' \
        create_archive "$DIRECTORY/arm64.tar" arm64 attestation

    run "$SCRIPT"

    [[ $status -eq 0 ]]
    [[ $(get_index | jq --compact-output '.annotations') == \
        '{"org.opencontainers.image.description":"Příklad"}' ]]
    [[ $(jq '.manifests[0].size' "$BATS_TEST_TMPDIR/result/index.json") -eq $(get_index | wc --bytes) ]]
}
