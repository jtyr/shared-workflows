#!/usr/bin/env bats

function setup() {
    load '../../../tests/common'

    SCRIPT="$BATS_TEST_DIRNAME/../scripts/publish-chart.sh"

    export GITHUB_OUTPUT="$BATS_TEST_TMPDIR/output"
    export PUSHED="$BATS_TEST_TMPDIR/pushed"
    export DIRECTORY="$BATS_TEST_TMPDIR/package"
    export REPOSITORY='ghcr.io/Foo/helm/bar'
    export REMOTE_ERROR='not found'
    DIGEST="sha256:$(printf 'a%.0s' {1..64})"
    export DIGEST
    unset GITHUB_ACTIONS
    setup_mocks

    mkdir "$DIRECTORY"
    touch "$DIRECTORY/foo-0.1.0.tgz"
}

@test 'fails without a package' {
    rm "$DIRECTORY/foo-0.1.0.tgz"

    run "$SCRIPT"

    [[ $status -eq 1 ]]
    [[ $output == *'found 0'* ]]
}

@test 'publishes a new version' {
    run "$SCRIPT"

    [[ $status -eq 0 ]]
    [[ $(< "$PUSHED") == 'oci://ghcr.io/foo/helm/bar' ]]
    [[ $(get_output name) == 'ghcr.io/foo/helm/bar/foo' ]]
    [[ $(get_output version) == '0.1.0' ]]
    [[ $(get_output digest) == "$DIGEST" ]]
}

@test 'does not repeat the name of the repository' {
    REPOSITORY='ghcr.io/bar/helm/Foo' run "$SCRIPT"

    [[ $status -eq 0 ]]
    [[ $(< "$PUSHED") == 'oci://ghcr.io/bar/helm' ]]
    [[ $(get_output name) == 'ghcr.io/bar/helm/foo' ]]
}

@test 'publishes the first version of a package' {
    REMOTE_ERROR='denied: requested access to the resource is denied' run "$SCRIPT"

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
