#!/usr/bin/env bats

function setup() {
    load '../../../tests/common'

    SCRIPT="$BATS_TEST_DIRNAME/../scripts/setup-tools.sh"

    export RUNNER_TEMP="$BATS_TEST_TMPDIR"
    export GITHUB_PATH="$BATS_TEST_TMPDIR/path"
    unset GITHUB_ACTIONS
    setup_mocks

    # Release with a fake Kubeconform
    mkdir "$BATS_TEST_TMPDIR/release"
    echo 'binary' > "$BATS_TEST_TMPDIR/release/kubeconform"
    export ARCHIVE="$BATS_TEST_TMPDIR/kubeconform-linux-amd64.tar.gz"
    tar --create --gzip --file "$ARCHIVE" \
        --directory "$BATS_TEST_TMPDIR/release" kubeconform
    DIGEST="sha256:$(sha256sum "$ARCHIVE" | cut --delimiter ' ' --fields 1)"
    export DIGEST

    mock uname <<< 'echo x86_64'
    mock gh <<'MOCK'
if [[ $1 == 'api' ]]; then
    echo "{\"assets\": [{\"name\": \"$(basename "$ARCHIVE")\", \"digest\": \"$DIGEST\"}]}"
else
    cp "$ARCHIVE" "${@: -1}"
fi
MOCK
}

@test 'fails with an unknown tool' {
    run "$SCRIPT" foo

    [[ $status -eq 1 ]]
    [[ $output == *'Usage:'* ]]
}

@test 'fails without a version' {
    KUBECONFORM_VERSION='' run "$SCRIPT" kubeconform

    [[ $status -eq 1 ]]
}

@test 'installs a tool and adds it to the path' {
    KUBECONFORM_VERSION='v1' run "$SCRIPT" kubeconform

    [[ $status -eq 0 ]]
    [[ $(< "$RUNNER_TEMP/tools/bin/kubeconform") == 'binary' ]]
    [[ $(< "$GITHUB_PATH") == "$RUNNER_TEMP/tools/bin" ]]
}

@test 'fails if the digest does not match' {
    DIGEST="sha256:$(printf '0%.0s' {1..64})"

    KUBECONFORM_VERSION='v1' run "$SCRIPT" kubeconform

    [[ $status -ne 0 ]]
    [[ ! -e $RUNNER_TEMP/tools/bin/kubeconform ]]
}

@test 'fails if there is no digest' {
    DIGEST='' KUBECONFORM_VERSION='v1' run "$SCRIPT" kubeconform

    [[ $status -eq 1 ]]
    [[ $output == *'No digest found'* ]]
}
