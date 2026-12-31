#!/usr/bin/env bash

set -euo pipefail

# shellcheck source=.github/actions/common.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../common.sh"

# Limit of rows per platform. GitHub accepts summaries up to 1 MiB.
MAX_ROWS=100

# Create a layout containing only a single manifest as Trivy scans only one
# platform of a multi-platform image.
function select_manifest() {
    local descriptor=$1
    local target=$2

    mkdir "$target"
    ln --symbolic "$tmp_dir/image/blobs" "$target/blobs"
    cp "$tmp_dir/image/oci-layout" "$target/"
    jq '{schemaVersion: 2, manifests: [.]}' <<< "$descriptor" > "$target/index.json"
}

# Add the findings of a platform to the job summary.
function summarize() {
    local platform=$1
    local findings=$2
    local count=$3

    echo "### Vulnerabilities in $name ($platform)"
    echo

    if [[ $count -eq 0 ]]; then
        echo "No vulnerabilities found (severity: $SEVERITY)."
    else
        echo '| Severity | Vulnerability | Package | Installed | Fixed |'
        echo '| --- | --- | --- | --- | --- |'
        jq --raw-output --argjson max "$MAX_ROWS" '.[:$max][] |
            [.Severity, "[\(.VulnerabilityID)](\(.PrimaryURL // ""))", .PkgName, .InstalledVersion, .FixedVersion // ""] |
            map(gsub("\\|"; "\\|")) | "| \(join(" | ")) |"' <<< "$findings"

        if [[ $count -gt $MAX_ROWS ]]; then
            echo
            echo "Only the first $MAX_ROWS of $count findings are listed."
        fi
    fi

    echo
}

function main() {
    local index manifests descriptor platform report findings count
    local total=0
    local args=()

    require_env ARCHIVE SEVERITY

    if [[ ${IGNORE_UNFIXED:-false} == 'true' ]]; then
        args+=(--ignore-unfixed)
    fi

    tmp_dir=$(mktemp --directory)
    trap 'rm --recursive --force "$tmp_dir"' EXIT

    mkdir "$tmp_dir/image"
    tar --extract --file "$ARCHIVE" --directory "$tmp_dir/image"

    name=$(
        jq --raw-output '.manifests[0].annotations["org.opencontainers.image.title"]' \
            "$tmp_dir/image/index.json"
    )
    index=$(jq --raw-output '.manifests[0].digest' "$tmp_dir/image/index.json")

    # Attestations have an unknown platform
    mapfile -t manifests < <(
        jq --compact-output '.manifests[] | select(.platform.os != "unknown")' \
            "$tmp_dir/image/blobs/${index/://}"
    )

    if [[ ${#manifests[@]} -eq 0 ]]; then
        fail "No platforms found in $ARCHIVE."
    fi

    for descriptor in "${manifests[@]}"; do
        platform=$(jq --raw-output '.platform | "\(.os)/\(.architecture)"' <<< "$descriptor")
        select_manifest "$descriptor" "$tmp_dir/${platform//\//-}"
        report="$tmp_dir/${platform//\//-}.json"

        trivy image --input "$tmp_dir/${platform//\//-}" --scanners vuln \
            --severity "$SEVERITY" --format json --output "$report" \
            --no-progress "${args[@]}"

        findings=$(jq '[.Results[]?.Vulnerabilities[]?] | unique_by(.VulnerabilityID, .PkgName, .InstalledVersion)' "$report")
        count=$(jq 'length' <<< "$findings")
        total=$((total + count))

        summarize "$platform" "$findings" "$count" >> "${GITHUB_STEP_SUMMARY:-/dev/stdout}"
        msg notice "$name ($platform): $count vulnerabilities found (severity: $SEVERITY)."
    done

    set_output count "$total"

    if [[ $total -gt 0 && ${FAIL_ON_VULNERABILITIES:-false} == 'true' ]]; then
        fail "Found $total vulnerabilities in $name."
    fi
}

if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
    main "$@"
fi
