#!/usr/bin/env bats

function setup() {
    load '../../../tests/common'

    SCRIPT="$BATS_TEST_DIRNAME/../scripts/publish-image.sh"

    export GITHUB_OUTPUT="$BATS_TEST_TMPDIR/output"
    export PUSHED="$BATS_TEST_TMPDIR/pushed"
    export TAGGED="$BATS_TEST_TMPDIR/tagged"
    export ARCHIVE="$BATS_TEST_TMPDIR/foo.tar"
    export REPOSITORY='ghcr.io/Foo/docker/bar'
    export REMOTE_ERROR='MANIFEST_UNKNOWN: manifest unknown'
    export RETRY_DELAY=0
    unset GITHUB_ACTIONS FLOATING_TAGS UNAVAILABLE
    setup_mocks

    mkdir "$BATS_TEST_TMPDIR/archives"
    create_archive "$BATS_TEST_TMPDIR/archives/arm64.tar" arm64
    assemble '0.1.0'
}

# Create the archive with the version.
function assemble() {
    REMOTE_DIGEST=$(
        GITHUB_OUTPUT=/dev/stdout DIRECTORY="$BATS_TEST_TMPDIR/archives" \
            DESTINATION="$ARCHIVE" IMAGE_NAME='foo' IMAGE_VERSION="$1" \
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
    [[ ! -e $TAGGED ]]
}

@test 'does not repeat the name of the repository' {
    REPOSITORY='ghcr.io/bar/docker/Foo' FLOATING_TAGS='true' run "$SCRIPT"

    [[ $status -eq 0 ]]
    [[ $(< "$PUSHED") == 'ghcr.io/bar/docker/foo:0.1.0' ]]
    [[ $(get_output name) == 'ghcr.io/bar/docker/foo' ]]
    [[ $(sort --unique <(cut --delimiter ' ' --fields 1 "$TAGGED")) == "ghcr.io/bar/docker/foo@$REMOTE_DIGEST" ]]
}

@test 'moves the floating tags if requested' {
    assemble '1.2.3'

    FLOATING_TAGS='true' run "$SCRIPT"

    [[ $status -eq 0 ]]
    [[ $(cut --delimiter ' ' --fields 2 "$TAGGED" | xargs) == 'latest 1 1.2' ]]
    [[ $(sort --unique <(cut --delimiter ' ' --fields 1 "$TAGGED")) == "ghcr.io/foo/docker/bar/foo@$REMOTE_DIGEST" ]]
}

@test 'does not move the floating tags for a pre-release' {
    assemble '1.2.3-rc.1'

    FLOATING_TAGS='true' run "$SCRIPT"

    [[ $status -eq 0 ]]
    [[ $(< "$PUSHED") == 'ghcr.io/foo/docker/bar/foo:1.2.3-rc.1' ]]
    [[ ! -e $TAGGED ]]
}

@test 'publishes the first version of a package' {
    REMOTE_ERROR='DENIED: requested access to the resource is denied' run "$SCRIPT"

    [[ $status -eq 0 ]]
    [[ -e $PUSHED ]]
}

@test 'waits until the pushed image is available' {
    export UNAVAILABLE="$BATS_TEST_TMPDIR/unavailable"
    echo 3 > "$UNAVAILABLE"

    run "$SCRIPT"

    [[ $status -eq 0 ]]
    [[ $(< "$UNAVAILABLE") -eq 0 ]]
}

@test 'fails if the pushed image does not become available' {
    export UNAVAILABLE="$BATS_TEST_TMPDIR/unavailable"
    echo 100 > "$UNAVAILABLE"

    run "$SCRIPT"

    [[ $status -eq 1 ]]
    [[ $output == *'is not available'* ]]
}

@test 'continues if the same image is already published' {
    REMOTE_ERROR='' FLOATING_TAGS='true' run "$SCRIPT"

    [[ $status -eq 0 ]]
    [[ ! -e $PUSHED ]]
    [[ -e $TAGGED ]]
    [[ $(get_output digest) == "$REMOTE_DIGEST" ]]
}

@test 'fails if the version exists' {
    REMOTE_DIGEST='sha256:foo' REMOTE_ERROR='' run "$SCRIPT"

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
