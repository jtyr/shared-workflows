#!/usr/bin/env bats

function setup() {
    load '../../../tests/common'

    SCRIPT="$BATS_TEST_DIRNAME/../scripts/read-image.sh"

    export GITHUB_OUTPUT="$BATS_TEST_TMPDIR/output"
    export IMAGE_PATH="$BATS_TEST_TMPDIR/foo"
    export PLATFORMS='linux/amd64,linux/arm64'
    unset GITHUB_ACTIONS IMAGE_VERSION

    mkdir "$IMAGE_PATH"
    echo 'FROM scratch' > "$IMAGE_PATH/Dockerfile"
    echo '1.2.3' > "$IMAGE_PATH/.version"
}

@test 'reads the name, the version and the builds' {
    run "$SCRIPT"

    [[ $status -eq 0 ]]
    [[ $(get_output name) == 'foo' ]]
    [[ $(get_output version) == '1.2.3' ]]
    [[ $(get_output builds | jq --raw-output '.[] | "\(.platform) \(.arch) \(.runner)"') == \
        $'linux/amd64 amd64 ubuntu-latest\nlinux/arm64 arm64 ubuntu-24.04-arm' ]]
}

@test 'prefers the platforms file' {
    echo 'linux/arm64' > "$IMAGE_PATH/.platforms"

    run "$SCRIPT"

    [[ $status -eq 0 ]]
    [[ $(get_output builds | jq --compact-output 'map(.arch)') == '["arm64"]' ]]
}

@test 'fails without a Dockerfile' {
    rm "$IMAGE_PATH/Dockerfile"

    run "$SCRIPT"

    [[ $status -eq 1 ]]
    [[ $output == *'No Dockerfile'* ]]
}

@test 'fails without a version file' {
    rm "$IMAGE_PATH/.version"

    run "$SCRIPT"

    [[ $status -eq 1 ]]
    [[ $output == *'No .version file'* ]]
}

@test 'prefers the version from the variable' {
    IMAGE_VERSION='2.0.0' run "$SCRIPT"

    [[ $status -eq 0 ]]
    [[ $(get_output version) == '2.0.0' ]]

    rm "$IMAGE_PATH/.version"
    IMAGE_VERSION='2.0.0' run "$SCRIPT"

    [[ $status -eq 0 ]]
}

@test 'fails with an invalid version' {
    echo 'v1.2.3' > "$IMAGE_PATH/.version"

    run "$SCRIPT"

    [[ $status -eq 1 ]]
    [[ $output == *'not valid'* ]]
}

@test 'fails with an invalid name' {
    mv "$IMAGE_PATH" "$BATS_TEST_TMPDIR/Foo"

    IMAGE_PATH="$BATS_TEST_TMPDIR/Foo" run "$SCRIPT"

    [[ $status -eq 1 ]]
    [[ $output == *'not a valid image name'* ]]
}

@test 'fails with an unsupported platform' {
    PLATFORMS='linux/386' run "$SCRIPT"

    [[ $status -eq 1 ]]
    [[ $output == *'Unsupported platform linux/386'* ]]
}

@test 'fails without any platform' {
    PLATFORMS='' run "$SCRIPT"

    [[ $status -eq 1 ]]
    [[ $output == *'No platforms'* ]]
}
