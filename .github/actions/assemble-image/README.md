# Assemble image

Combine OCI archives built for individual platforms into a single multi-platform
OCI archive. Labels of the image which describe it (e.g.
`org.opencontainers.image.description`) are used as its annotations.

## Usage

```yaml
steps:
  - id: assemble
    uses: jtyr/shared-workflows/.github/actions/assemble-image@<sha> # <version>
    with:
      directory: ${{ runner.temp }}/builds
      name: myimage
      version: 1.2.3
      destination: ${{ runner.temp }}/image.tar
```

## Inputs

| Name          | Default  | Description                                                  |
| ------------- | -------- | ------------------------------------------------------------ |
| `directory`   | required | Directory with the OCI archives (`*.tar`), one per platform. |
| `name`        | required | Name of the image. Stored in the archive.                    |
| `version`     | required | Version of the image. Stored in the archive.                 |
| `destination` | required | Path to the created archive.                                 |

## Outputs

| Name     | Description          |
| -------- | -------------------- |
| `digest` | Digest of the image. |
