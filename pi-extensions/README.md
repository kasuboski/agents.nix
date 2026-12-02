# pi-extensions

First-party Pi extensions maintained in this repository. Skills live in [`../skills/`](../skills/). Snapshot imported from `kasuboski/pi-extensions` revision `92e0c102e4a6bb60d822ab481aad9bb5fc031a9d`; subsequent changes belong in this tree.

## Development

From the repository root, use the same Nix package that ships the extensions, skills, and themes:

```bash
nix run .#pi-ext
nix run .#pi-ext -- --help
```

Nix picks up edits to tracked files. For a new file, run `git add -N <path>` so the Git flake sees it. Edit skills in `skills/`; Nix adapts the vendored Matt Pocock collection for Pi at build time.

### Working on one extension

To load an extension directly from the checkout without rebuilding the bundle, use plain Pi. From the repository root:

```bash
nix run .#pi -- --no-extensions -e ./pi-extensions/extensions/telemetry
```

For direct loading, tests, and typechecks, install local dependencies from this directory using the pinned Node version:

```bash
mise install
mise exec node@24.20.0 -- npm ci --ignore-scripts
for dir in extensions/*; do
  if [[ -f "$dir/package-lock.json" ]]; then
    (cd "$dir" && mise exec node@24.20.0 -- npm ci --ignore-scripts)
  fi
done
```

Run tests and typechecks from this directory with `mise exec node@24.20.0 -- mise run precommit` (or invoke individual `mise run test-*` and `mise run typecheck-*` tasks).

## Structure

Nix builds the extensions through `packages/build-pi-extensions.nix`. Edit extension sources here; dependency lockfile changes require updating the corresponding Nix npm dependency hash and validating with a real `nix build .#pi-ext --no-link --keep-going`.
