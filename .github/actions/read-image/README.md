# Read image

Read the details of a Docker image from its directory.

## Usage

```yaml
steps:
  - uses: actions/checkout@<sha> # <version>

  - id: read
    uses: jtyr/shared-workflows/.github/actions/read-image@<sha> # <version>
    with:
      path: myimage
```

## Inputs

| Name        | Default                   | Description                                                                                                        |
| ----------- | ------------------------- | ------------------------------------------------------------------------------------------------------------------ |
| `path`      | required                  | Directory with the `Dockerfile`, the `.version` file and optionally the `.platforms` file (one platform per line). |
| `version`   |                           | Version of the image. Used instead of the `.version` file.                                                         |
| `platforms` | `linux/amd64,linux/arm64` | Platforms separated by a space or a comma. Used if there is no `.platforms` file.                                  |

## Outputs

| Name      | Description                                                              |
| --------- | ------------------------------------------------------------------------ |
| `name`    | Name of the image (name of the directory).                               |
| `version` | Version of the image.                                                    |
| `builds`  | JSON list of builds (`platform`, `arch` and `runner`), one per platform. |

## Builds

The list `builds` can be used as a matrix. It has the following format:

```json
[
  {
    "platform": "linux/arm64",
    "arch": "arm64",
    "runner": "ubuntu-24.04-arm"
  }
]
```
