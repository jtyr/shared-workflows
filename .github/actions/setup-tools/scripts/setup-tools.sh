#!/usr/bin/env bash

set -euo pipefail

# shellcheck source=.github/actions/common.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../common.sh"

# Print the architecture. The arguments are the names used by the project for
# amd64 and arm64.
function arch() {
    case $(uname --machine) in
        x86_64) echo "$1" ;;
        aarch64 | arm64) echo "$2" ;;
        *) fail "Unsupported architecture $(uname --machine)." ;;
    esac
}

# Download a release asset and verify it against the digest known to GitHub.
function download_asset() {
    local repo=$1
    local tag=$2
    local asset=$3
    local digest

    digest=$(
        gh api "repos/$repo/releases/tags/$tag" |
            jq --raw-output --arg name "$asset" \
                '.assets[] | select(.name == $name) | .digest // ""'
    )

    if [[ $digest != sha256:* ]]; then
        fail "No digest found for $asset in $repo $tag."
    fi

    gh release download "$tag" --repo "$repo" --pattern "$asset" --dir "$tmp_dir"
    echo "${digest#sha256:}  $tmp_dir/$asset" | sha256sum --check --quiet
}

# Extract a file from the downloaded archive into the bin directory.
function install_from_archive() {
    local archive=$1
    local file=$2

    tar --extract --file "$tmp_dir/$archive" --directory "$tmp_dir" "$file"
    install "$tmp_dir/$file" "$bin_dir/"
}

function install_bats() {
    require_env BATS_VERSION

    git -c advice.detachedHead=false clone --quiet --depth 1 \
        --branch "$BATS_VERSION" \
        https://github.com/bats-core/bats-core.git "$tmp_dir/bats"
    "$tmp_dir/bats/install.sh" "$(dirname "$bin_dir")"
}

function install_crane() {
    require_env CRANE_VERSION

    local archive
    archive="go-containerregistry_Linux_$(arch x86_64 arm64).tar.gz"

    download_asset google/go-containerregistry "$CRANE_VERSION" "$archive"
    install_from_archive "$archive" crane
}

function install_helm() {
    require_env HELM_VERSION HELM_UNITTEST_VERSION

    local platform archive
    platform="linux-$(arch amd64 arm64)"
    archive="helm-$HELM_VERSION-$platform.tar.gz"

    curl --fail --silent --show-error --location --retry 3 \
        --output-dir "$tmp_dir" \
        --remote-name "https://get.helm.sh/$archive" \
        --remote-name "https://get.helm.sh/$archive.sha256sum"
    (cd "$tmp_dir" && sha256sum --check --quiet "$archive.sha256sum")
    install_from_archive "$archive" "$platform/helm"

    # Helm can't verify plugins installed from Git
    "$bin_dir/helm" plugin install --verify=false \
        --version "$HELM_UNITTEST_VERSION" \
        https://github.com/helm-unittest/helm-unittest.git
}

function install_helm_docs() {
    require_env HELM_DOCS_VERSION

    local archive
    archive="helm-docs_${HELM_DOCS_VERSION#v}_Linux_$(arch x86_64 arm64).tar.gz"

    download_asset norwoodj/helm-docs "$HELM_DOCS_VERSION" "$archive"
    install_from_archive "$archive" helm-docs
}

function install_kubeconform() {
    require_env KUBECONFORM_VERSION

    local archive
    archive="kubeconform-linux-$(arch amd64 arm64).tar.gz"

    download_asset yannh/kubeconform "$KUBECONFORM_VERSION" "$archive"
    install_from_archive "$archive" kubeconform
}

function install_pre_commit() {
    require_env PRE_COMMIT_VERSION

    local asset="pre-commit-${PRE_COMMIT_VERSION#v}.pyz"

    download_asset pre-commit/pre-commit "$PRE_COMMIT_VERSION" "$asset"
    install "$tmp_dir/$asset" "$bin_dir/pre-commit"
}

function install_shellcheck() {
    require_env SHELLCHECK_VERSION

    local archive
    archive="shellcheck-$SHELLCHECK_VERSION.linux.$(arch x86_64 aarch64).tar.gz"

    download_asset koalaman/shellcheck "$SHELLCHECK_VERSION" "$archive"
    install_from_archive "$archive" "shellcheck-$SHELLCHECK_VERSION/shellcheck"
}

function install_trivy() {
    require_env TRIVY_VERSION

    local archive
    archive="trivy_${TRIVY_VERSION#v}_Linux-$(arch 64bit ARM64).tar.gz"

    download_asset aquasecurity/trivy "$TRIVY_VERSION" "$archive"
    install_from_archive "$archive" trivy
}

function main() {
    local cmd=${1:-}

    bin_dir="${RUNNER_TEMP:-/tmp}/tools/bin"
    tmp_dir=$(mktemp --directory)
    trap 'rm --recursive --force "$tmp_dir"' EXIT

    mkdir --parents "$bin_dir"
    echo "$bin_dir" >> "${GITHUB_PATH:-/dev/null}"

    case $cmd in
        bats) install_bats ;;
        crane) install_crane ;;
        helm) install_helm ;;
        helm-docs) install_helm_docs ;;
        kubeconform) install_kubeconform ;;
        pre-commit) install_pre_commit ;;
        shellcheck) install_shellcheck ;;
        trivy) install_trivy ;;
        *) fail "Usage: $0 {bats|crane|helm|helm-docs|kubeconform|pre-commit|shellcheck|trivy}" ;;
    esac
}

if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
    main "$@"
fi
