# Shared workflows

Reusable GitHub workflows and actions.

## Usage

Pin the workflows and actions to the commit SHA of a release. The workflows use
their own actions from the same commit.

```yaml
jobs:
  preCommit:
    uses: jtyr/shared-workflows/.github/workflows/pre-commit.yaml@<sha> # <version>
    with:
      installHelm: true
```

All inputs and outputs are described in the individual workflow and action
files.

## Workflows

| Workflow                    | Description                                       |
| --------------------------- | ------------------------------------------------- |
| `pre-commit.yaml`           | Install the selected tools and run `pre-commit`.  |
| `docker-build.yaml`         | Build and scan an image, save it as an artifact.  |
| `docker-publish.yaml`       | Publish and sign an image from an artifact.       |
| `docker-build-publish.yaml` | Build, scan and publish an image.                 |
| `helm-build.yaml`           | Lint and package a chart, save it as an artifact. |
| `helm-functest.yaml`        | Run functional tests of a chart in K3d clusters.  |
| `helm-publish.yaml`         | Publish and sign a chart from an artifact.        |
| `helm-build-publish.yaml`   | Build and publish a chart.                        |

Charts are published as `ghcr.io/<owner>/helm/<repository>/<chart>` and images
as `ghcr.io/<owner>/docker/<repository>/<image>`. The last part is left out if
the chart or image has the same name as the repository (e.g.
`ghcr.io/<owner>/docker/<repository>`). Publishing fails if the version already
exists.

### Release charts

This releases all charts whose version has changed:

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
      charts: ${{ steps.detect.outputs.released }}
      hasCharts: ${{ steps.detect.outputs.hasReleased }}
    steps:
      - uses: actions/checkout@<sha> # <version>
        with:
          fetch-depth: 0

      - id: detect
        uses: jtyr/shared-workflows/.github/actions/detect-changes@<sha> # <version>
        with:
          path: charts
          marker: Chart.yaml
          versionFile: Chart.yaml

  publish:
    needs: detectChanges
    if: needs.detectChanges.outputs.hasCharts == 'true'
    permissions:
      attestations: write
      contents: read
      id-token: write
      packages: write
    strategy:
      fail-fast: false
      matrix:
        chart: ${{ fromJSON(needs.detectChanges.outputs.charts) }}
    uses: jtyr/shared-workflows/.github/workflows/helm-build-publish.yaml@<sha> # <version>
    with:
      path: ${{ matrix.chart.path }}
```

### Test charts

The `helm-functest.yaml` workflow runs the tests from the `tests/functest`
directory of the chart by
[`helm-functest`](https://github.com/jtyr/helm-functest). Charts without tests
are skipped:

```yaml
uses: jtyr/shared-workflows/.github/workflows/helm-functest.yaml@<sha> # <version>
with:
  path: charts/mychart
```

### Release images

The same workflow releases images if it uses `docker-build-publish.yaml` and the
following inputs of the `detect-changes` action:

```yaml
with:
  path: .
  marker: Dockerfile
```

Every image has its own directory. The name of the directory is the name of the
image:

| File         | Description                                                   |
| ------------ | ------------------------------------------------------------- |
| `Dockerfile` | Definition of the image.                                      |
| `.version`   | Version of the image (e.g. `1.2.3`).                          |
| `.platforms` | Optional list of platforms, one per line.                     |

The supported platforms are `linux/amd64` and `linux/arm64`. Images are built for
both of them by default, each on a native runner. The images contain an SBOM.

The version is passed to the build as the `VERSION` argument, so it can be used
in the `Dockerfile` by `ARG VERSION`.

The labels `org.opencontainers.image.description` and
`org.opencontainers.image.licenses` from the `Dockerfile` are shown on the page
of the package.

A repository with a single image can have the `Dockerfile` in its root
(`path: .`). Use the `version` input if the version comes from a Git tag instead
of the `.version` file, and the `floatingTags` input to move also the `latest`,
`<major>` and `<major>.<minor>` tags.

The images are scanned by Trivy. The findings are listed in the summary of the
workflow run and don't block the release by default:

| Input                   | Default    | Description                         |
| ----------------------- | ---------- | ----------------------------------- |
| `scanSeverity`          | `CRITICAL` | Reported severities.                |
| `scanIgnoreUnfixed`     | `false`    | Ignore vulnerabilities without fix. |
| `failOnVulnerabilities` | `false`    | Fail if anything is found.          |

### Private repositories

Set `sign` and `provenance` to `false` in private repositories. The signature
is recorded in a public log including the name of the repository, and the
attestations require GitHub Enterprise Cloud.

## Actions

| Action           | Description                                           |
| ---------------- | ----------------------------------------------------- |
| `assemble-image` | Combine platforms into a single multi-platform image. |
| `detect-changes` | Detect which charts or images have changed.           |
| `package-chart`  | Lint and package a chart.                             |
| `publish-chart`  | Push a chart into an OCI registry.                    |
| `publish-image`  | Push an image into a registry.                        |
| `read-image`     | Read the name, version and platforms of an image.     |
| `scan-image`     | Scan an image for vulnerabilities by Trivy.           |
| `setup-tools`    | Install tools (Bats, Go, Helm, Trivy, etc.).          |

### Change detection

The `detect-changes` action works with any directories that contain a marker
file:

| Input         | Charts       | Images       |
| ------------- | ------------ | ------------ |
| `path`        | `charts`     | `.`          |
| `marker`      | `Chart.yaml` | `Dockerfile` |
| `versionFile` | `Chart.yaml` | `.version`   |

It provides the lists `changed` (any file has changed) and `released` (the
version has changed) in the following format:

```json
[
  {
    "name": "example",
    "path": "charts/example",
    "version": "0.1.0"
  }
]
```

## Author

Jiri Tyr
