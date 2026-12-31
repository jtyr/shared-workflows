# Docker publish

Publish, sign and optionally attest a Docker image from an artifact created by
the [`docker-build`](docker-build.md) workflow. Publishing fails if the version
already exists with a different image. Use the
[`docker-build-publish`](docker-build-publish.md) workflow to do everything at
once.

## Usage

```yaml
jobs:
  myJob:
    needs: build
    permissions:
      attestations: write
      contents: read
      id-token: write
      packages: write
    uses: jtyr/shared-workflows/.github/workflows/docker-publish.yaml@<sha> # <version>
    with:
      artifactName: ${{ needs.build.outputs.artifactName }}
      provenance: true
```

## Inputs

| Name                    | Default    | Description                                                                                                                                                           |
| ----------------------- | ---------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `artifactName`          | required   | Name of the artifact created by the `docker-build` workflow.                                                                                                          |
| `registry`              | `ghcr.io`  | Registry where the image is published.                                                                                                                                |
| `repository`            |            | Repository in the registry without the image name, `<owner>/docker/<repository name>` by default. The image name is not added if the repository already ends with it. |
| `floatingTags`          | `false`    | Whether to move also the `latest`, `<major>` and `<major>.<minor>` tags. Ignored for pre-releases.                                                                    |
| `sign`                  | `true`     | Whether to sign the image by Cosign. The signature is recorded in a public log, including the name of the GitHub repository.                                          |
| `provenance`            | `false`    | Whether to attest that the image was built by the calling workflow. Enable it only if the image was built in the same workflow run.                                   |
| `scan`                  | `true`     | Whether to scan the image before it's published.                                                                                                                      |
| `scanSeverity`          | `CRITICAL` | Severities reported by the scan, separated by a comma.                                                                                                                |
| `scanIgnoreUnfixed`     | `false`    | Whether the scan ignores vulnerabilities without a fix.                                                                                                               |
| `failOnVulnerabilities` | `false`    | Whether to fail if the scan finds any vulnerability.                                                                                                                  |

## Outputs

| Name      | Description                                           |
| --------- | ----------------------------------------------------- |
| `name`    | Full name of the published image without the version. |
| `version` | Version of the published image.                       |
| `digest`  | Digest of the published image.                        |

## Name of the package

The image is published as `ghcr.io/<owner>/docker/<repository>/<image>`. The
last part is left out if the image has the same name as the repository.

## Private repositories

Set `sign` and `provenance` to `false` in private repositories. The signature is
recorded in a public log including the name of the repository, and the
attestations require GitHub Enterprise Cloud.
