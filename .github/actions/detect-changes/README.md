# Detect changes

Detect which items (directories with a marker file, e.g. Helm charts or Docker
images) have changed. Requires a checkout with the full history.

## Usage

```yaml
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
```

## Inputs

| Name          | Default    | Description                                                                                                                  |
| ------------- | ---------- | ---------------------------------------------------------------------------------------------------------------------------- |
| `path`        | `.`        | Directory that contains the item directories.                                                                                |
| `marker`      | required   | File that identifies a directory as an item.                                                                                 |
| `versionFile` | `.version` | File with the version of the item. The `version` key is used if it is a YAML file, otherwise the whole content.              |
| `related`     |            | Items to test when another item changes, one `<name>: <directory>` per line. These directories are never listed as released. |
| `all`         | `false`    | List all items as changed.                                                                                                   |

## Outputs

| Name          | Description                                                              |
| ------------- | ------------------------------------------------------------------------ |
| `changed`     | JSON list of items (`name`, `path` and `version`) with any changed file. |
| `released`    | JSON list of items whose version has changed.                            |
| `hasChanged`  | Whether there is any changed item.                                       |
| `hasReleased` | Whether there is any released item.                                      |

## Items

The action works with any directories that contain a marker file:

| Input         | Charts       | Images       |
| ------------- | ------------ | ------------ |
| `path`        | `charts`     | `.`          |
| `marker`      | `Chart.yaml` | `Dockerfile` |
| `versionFile` | `Chart.yaml` | `.version`   |

The lists `changed` and `released` have the following format:

```json
[
  {
    "name": "example",
    "path": "charts/example",
    "version": "0.1.0"
  }
]
```
