# Helm publish

Publish, sign and optionally attest a Helm chart from an artifact created by the
[`helm-build`](helm-build.md) workflow. Publishing fails if the version already
exists. Use the [`helm-build-publish`](helm-build-publish.md) workflow to do
everything at once.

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
    uses: jtyr/shared-workflows/.github/workflows/helm-publish.yaml@<sha> # <version>
    with:
      artifactName: ${{ needs.build.outputs.artifactName }}
      provenance: true
```

## Inputs

| Name           | Default   | Description                                                                                                                                                         |
| -------------- | --------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `artifactName` | required  | Name of the artifact with a single chart package.                                                                                                                   |
| `registry`     | `ghcr.io` | Registry where the chart is published.                                                                                                                              |
| `repository`   |           | Repository in the registry without the chart name, `<owner>/helm/<repository name>` by default. The chart name is not added if the repository already ends with it. |
| `sign`         | `true`    | Whether to sign the chart by Cosign. The signature is recorded in a public log, including the name of the GitHub repository.                                        |
| `provenance`   | `false`   | Whether to attest that the chart was built by the calling workflow. Enable it only if the chart was built in the same workflow run.                                 |

## Outputs

| Name      | Description                                           |
| --------- | ----------------------------------------------------- |
| `name`    | Full name of the published chart without the version. |
| `version` | Version of the published chart.                       |
| `digest`  | Digest of the published chart.                        |

## Name of the package

The chart is published as `ghcr.io/<owner>/helm/<repository>/<chart>`. The last
part is left out if the chart has the same name as the repository.

## Private repositories

Set `sign` and `provenance` to `false` in private repositories. The signature is
recorded in a public log including the name of the repository, and the
attestations require GitHub Enterprise Cloud.
