# Changelog

## Unreleased · December 2026

### Changes

- Reuse the current step’s library directories across manifest inspections. The next step reads the index again so library changes become visible.
- Before a worker appends output, rotate a log larger than 512 KiB into `worker.log.1`, retaining one previous log.

### Validation

The release-branch fixture exercised a production step with 20 manifests. It recorded 20 manifest opens and one library index open. It also checked classification of present and absent manifests and verified log contents at the 512 KiB threshold and one byte above it.

In the independent 20-manifest helper benchmark, sharing the directory list reduced index reads from 20 to one. Median CPU time fell from 0.61 to 0.21 ms on Arch and from 1.04 to 0.37 ms on the CachyOS Deck. The single-file plugin in this branch is 41,644 bytes.

To reproduce the fixture from the repository root, run the following command.

```sh
(
  set -eu
  fixture=$(mktemp -d)
  trap 'rm -rf -- "$fixture"' EXIT
  mkdir "$fixture/steamapps"
  env -i PATH=/usr/bin:/bin HOME="$fixture" HOLLOWBRIDGE_STATE_DIR="$fixture/state" \
    HOLLOWBRIDGE_STEAM_ROOT="$fixture" luajit tests/test_filesystem.lua hollowbridge.lua "$fixture"
)
```

From the repository root, run `sha256sum -c SHA256SUMS` to verify the changed source, tests and documentation.
