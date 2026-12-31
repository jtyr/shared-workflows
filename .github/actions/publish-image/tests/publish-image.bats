#!/usr/bin/env bats

function setup() {
    load '../../../tests/common'

    SCRIPT="$BATS_TEST_DIRNAME/../scripts/publish-image.sh"

    export GITHUB_OUTPUT="$BATS_TEST_TMPDIR/output"
    export PUSHED="$BATS_TEST_TMPDIR/pushed"
    export ARCHIVE="$BATS_TEST_TMPDIR/foo.tar"
    export REPOSITORY='ghcr.io/Foo/docker/bar'
    export REMOTE_ERROR='MANIFEST_UNKNOWN: manifest unknown'
    unset GITHUB_ACTIONS
    setup_mocks

    mkdir "$BATS_TEST_TMPDIR/archives"
    create_archive "$BATS_TEST_TMPDIR/archives/arm64.tar" arm64
    REMOTE_DIGEST=$(
        GITHUB_OUTPUT=/dev/stdout DIRECTORY="$BATS_TEST_TMPDIR/archives" \
            DESTINATION="$ARCHIVE" IMAGE_NAME='foo' IMAGE_VERSION='0.1.0' \
            "$BATS_TEST_DIRNAME/../../assemble-image/scripts/assemble-image.sh" |
            sed --quiet 's/^digest=//p'
    )
    export REMOTE_DIGEST
}

@test 'publishes a new version' {
    run "$SCRIPT"

    [[ $status -eq 0 ]]
    [[ $(< "$PUSHED") == 'ghcr.io/foo/docker/bar/foo:0.1.0' ]]
    [[ $(get_output name) == 'ghcr.io/foo/docker/bar/foo' ]]
    [[ $(get_output version) == '0.1.0' ]]
    [[ $(get_output digest) == "$REMOTE_DIGEST" ]]
}

@test 'publishes the first version of a package' {
    REMOTE_ERROR='DENIED: requested access to the resource is denied' run "$SCRIPT"

    [[ $status -eq 0 ]]
    [[ -e $PUSHED ]]
}

@test 'fails if the version exists' {
    REMOTE_ERROR='' run "$SCRIPT"

    [[ $status -eq 1 ]]
    [[ $output == *'already exists'* ]]
    [[ ! -e $PUSHED ]]
}

@test 'fails if the registry is not available' {
    REMOTE_ERROR='connection refused' run "$SCRIPT"

    [[ $status -eq 1 ]]
    [[ ! -e $PUSHED ]]
}

@test 'fails if the published digest is different' {
    REMOTE_DIGEST='sha256:foo' run "$SCRIPT"

    [[ $status -eq 1 ]]
    [[ $output == *"doesn't match"* ]]
}
