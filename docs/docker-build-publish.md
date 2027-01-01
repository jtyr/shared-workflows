# Docker build and publish

Build, scan, publish and sign a multi-platform Docker image. It combines the
[`docker-build`](docker-build.md) workflow, which describes the files of the
image, and the [`docker-publish`](docker-publish.md) workflow.

## Usage

```yaml
jobs:
  myJob:
    permissions:
      attestations: write
      contents: read
      id-token: write
      packages: write
    uses: jtyr/shared-workflows/.github/workflows/docker-build-publish.yaml@<sha> # <version>
    with:
      path: myimage
```

## Inputs

| Name                    | Default                   | Description                                                                                                                                                           |
| ----------------------- | ------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `path`                  | required                  | Directory with the `Dockerfile`, the `.version` file and optionally the `.platforms` file.                                                                            |
| `version`               |                           | Version of the image. Used instead of the `.version` file.                                                                                                            |
| `platforms`             | `linux/amd64,linux/arm64` | Platforms separated by a comma. Used if there is no `.platforms` file.                                                                                                |
| `registry`              | `ghcr.io`                 | Registry where the image is published.                                                                                                                                |
| `repository`            |                           | Repository in the registry without the image name, `<owner>/docker/<repository name>` by default. The image name is not added if the repository already ends with it. |
| `floatingTags`          | `false`                   | Whether to move also the `latest`, `<major>` and `<major>.<minor>` tags. Ignored for pre-releases.                                                                    |
| `sign`                  | `true`                    | Whether to sign the image by Cosign. The signature is recorded in a public log, including the name of the GitHub repository.                                          |
| `provenance`            | `true`                    | Whether to attest how the image was built.                                                                                                                            |
| `sbom`                  | `true`                    | Whether to attach an SBOM to the image.                                                                                                                               |
| `scanSeverity`          | `CRITICAL`                | Severities reported by the scan, separated by a comma.                                                                                                                |
| `scanIgnoreUnfixed`     | `false`                   | Whether the scan ignores vulnerabilities without a fix.                                                                                                               |
| `failOnVulnerabilities` | `false`                   | Whether to fail if the scan finds any vulnerability. The image isn't published in that case.                                                                          |

## Outputs

| Name      | Description                                           |
| --------- | ----------------------------------------------------- |
| `name`    | Full name of the published image without the version. |
| `version` | Version of the published image.                       |
| `digest`  | Digest of the published image.                        |

## Version from a Git tag

Use the `version` input if the version comes from a Git tag instead of the
`.version` file, and the `floatingTags` input to move also the `latest`,
`<major>` and `<major>.<minor>` tags:

```yaml
with:
  path: .
  version: ${{ needs.tag.outputs.tag }}
  floatingTags: true
```

## Release of changed images

This releases all images whose version has changed:

```yaml
name: Release

on:
  push:
    branches:
      - main

permissions:
  contents: read

jobs:
  detectChanges:
    runs-on: ubuntu-latest
    outputs:
      images: ${{ steps.detect.outputs.released }}
      hasImages: ${{ steps.detect.outputs.hasReleased }}
    steps:
      - uses: actions/checkout@<sha> # <version>
        with:
          fetch-depth: 0

      - id: detect
        uses: jtyr/shared-workflows/.github/actions/detect-changes@<sha> # <version>
        with:
          path: .
          marker: Dockerfile

  publish:
    needs: detectChanges
    if: needs.detectChanges.outputs.hasImages == 'true'
    permissions:
      attestations: write
      contents: read
      id-token: write
      packages: write
    strategy:
      fail-fast: false
      matrix:
        image: ${{ fromJSON(needs.detectChanges.outputs.images) }}
    uses: jtyr/shared-workflows/.github/workflows/docker-build-publish.yaml@<sha> # <version>
    with:
      path: ${{ matrix.image.path }}
```

## Name of the package

The image is published as `ghcr.io/<owner>/docker/<repository>/<image>`. The
last part is left out if the image has the same name as the repository.

## Scan

The image is scanned by Trivy. The findings are listed in the summary of the
workflow run and don't fail it unless `failOnVulnerabilities` is enabled.

## Private repositories

Set `sign` and `provenance` to `false` in private repositories. The signature is
recorded in a public log including the name of the repository, and the
attestations require GitHub Enterprise Cloud.
