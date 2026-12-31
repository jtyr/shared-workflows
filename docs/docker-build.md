# Docker build

Build a multi-platform Docker image, scan it and save it as an artifact. The
image is not published.

## Usage

```yaml
jobs:
  myJob:
    uses: jtyr/shared-workflows/.github/workflows/docker-build.yaml@<sha> # <version>
    with:
      path: myimage
```

## Inputs

| Name                    | Default                   | Description                                                                                |
| ----------------------- | ------------------------- | ------------------------------------------------------------------------------------------ |
| `path`                  | required                  | Directory with the `Dockerfile`, the `.version` file and optionally the `.platforms` file. |
| `version`               |                           | Version of the image. Used instead of the `.version` file.                                 |
| `platforms`             | `linux/amd64,linux/arm64` | Platforms separated by a comma. Used if there is no `.platforms` file.                     |
| `artifactName`          |                           | Name of the artifact, `docker-<image name>` by default.                                    |
| `sbom`                  | `true`                    | Whether to attach an SBOM to the image.                                                    |
| `scanSeverity`          | `CRITICAL`                | Severities reported by the scan, separated by a comma.                                     |
| `scanIgnoreUnfixed`     | `false`                   | Whether the scan ignores vulnerabilities without a fix.                                    |
| `failOnVulnerabilities` | `false`                   | Whether to fail if the scan finds any vulnerability.                                       |

## Outputs

| Name           | Description                                |
| -------------- | ------------------------------------------ |
| `artifactName` | Name of the artifact with the OCI archive. |
| `name`         | Name of the image.                         |
| `version`      | Version of the image.                      |

## Files

Every image has its own directory. The name of the directory is the name of the
image. A repository with a single image can have the `Dockerfile` in its root
(`path: .`).

| File         | Description                               |
| ------------ | ----------------------------------------- |
| `Dockerfile` | Definition of the image.                  |
| `.version`   | Version of the image (e.g. `1.2.3`).      |
| `.platforms` | Optional list of platforms, one per line. |

The supported platforms are `linux/amd64` and `linux/arm64`. Images are built for
both of them by default, each on a native runner.

The version is passed to the build as the `VERSION` argument, so it can be used
in the `Dockerfile` by `ARG VERSION`.

The labels `org.opencontainers.image.description` and
`org.opencontainers.image.licenses` from the `Dockerfile` are shown on the page
of the package.

## Scan

The image is scanned by Trivy. The findings are listed in the summary of the
workflow run and don't fail it unless `failOnVulnerabilities` is enabled.
