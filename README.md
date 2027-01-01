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

The usage, inputs and outputs are described in the documentation of the
individual workflows and actions.

## Workflows

| Workflow                                               | Description                                       |
| ------------------------------------------------------ | ------------------------------------------------- |
| [`pre-commit`](docs/pre-commit.md)                     | Install the selected tools and run `pre-commit`.  |
| [`docker-build`](docs/docker-build.md)                 | Build and scan an image, save it as an artifact.  |
| [`docker-publish`](docs/docker-publish.md)             | Publish and sign an image from an artifact.       |
| [`docker-build-publish`](docs/docker-build-publish.md) | Build, scan and publish an image.                 |
| [`helm-build`](docs/helm-build.md)                     | Lint and package a chart, save it as an artifact. |
| [`helm-functest`](docs/helm-functest.md)               | Run functional tests of a chart in K3d clusters.  |
| [`helm-publish`](docs/helm-publish.md)                 | Publish and sign a chart from an artifact.        |
| [`helm-build-publish`](docs/helm-build-publish.md)     | Build and publish a chart.                        |

## Actions

| Action                                                       | Description                                           |
| ------------------------------------------------------------ | ----------------------------------------------------- |
| [`assemble-image`](.github/actions/assemble-image/README.md) | Combine platforms into a single multi-platform image. |
| [`detect-changes`](.github/actions/detect-changes/README.md) | Detect which charts or images have changed.           |
| [`package-chart`](.github/actions/package-chart/README.md)   | Lint and package a chart.                             |
| [`publish-chart`](.github/actions/publish-chart/README.md)   | Push a chart into an OCI registry.                    |
| [`publish-image`](.github/actions/publish-image/README.md)   | Push an image into a registry.                        |
| [`read-image`](.github/actions/read-image/README.md)         | Read the name, version and platforms of an image.     |
| [`scan-image`](.github/actions/scan-image/README.md)         | Scan an image for vulnerabilities by Trivy.           |
| [`setup-tools`](.github/actions/setup-tools/README.md)       | Install tools (Bats, Go, Helm, Trivy, etc.).          |

## Contribution

Every workflow is documented in `docs/<workflow>.md` and every action in its
`README.md`. The tests check that all inputs and outputs are listed there.

## Author

Jiri Tyr
