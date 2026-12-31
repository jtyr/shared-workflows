# Publish image

Push an OCI archive into a registry. Fails if the version already exists with a
different image. Requires Crane and being logged in to the registry.

## Usage

```yaml
steps:
  - uses: jtyr/shared-workflows/.github/actions/setup-tools@<sha> # <version>
    with:
      installCrane: true

  - uses: docker/login-action@<sha> # <version>
    with:
      registry: ghcr.io
      username: ${{ github.actor }}
      password: ${{ github.token }}

  - id: publish
    uses: jtyr/shared-workflows/.github/actions/publish-image@<sha> # <version>
    with:
      archive: ${{ runner.temp }}/image.tar
      repository: ghcr.io/my-org/docker/my-repo
```

## Inputs

| Name           | Default  | Description                                                                                                                                                     |
| -------------- | -------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `archive`      | required | Path to the OCI archive created by the `assemble-image` action.                                                                                                 |
| `repository`   | required | Registry and repository without the image name (e.g. `ghcr.io/jtyr/docker/docker-factory`). The image name is not added if the repository already ends with it. |
| `floatingTags` | `false`  | Whether to move also the `latest`, `<major>` and `<major>.<minor>` tags. Ignored for pre-releases.                                                              |

## Outputs

| Name      | Description                                           |
| --------- | ----------------------------------------------------- |
| `name`    | Full name of the published image without the version. |
| `version` | Version of the published image.                       |
| `digest`  | Digest of the published image.                        |
