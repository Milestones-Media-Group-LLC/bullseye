# Consumer setup

How a project (for example `jesus-football`, `SHAmen/ui/admin_mfe`) uses Bullseye.
No checkout, build script or wrapper is needed. Pin one commit SHA (or tag) in
each place below and bump them together.

## 1. Analyzer plugin (`analysis_options.yaml`)

```yaml
plugins:
  bullseye_plugin:
    git:
      url: https://github.com/Milestones-Media-Group-LLC/bullseye.git
      ref: <sha>
      path: packages/bullseye_plugin
```

The analyzer resolves the plugin in its own package, so it does not touch your
app's `pubspec.yaml` resolution. A cold start takes about 1 minute.
Bullseye is not a `dev_dependency`: it resolves, but the analyzer does not use it.

## 2. CLI and MCP server

```bash
dart pub global activate --source git \
  https://github.com/Milestones-Media-Group-LLC/bullseye.git \
  --git-path packages/bullseye_cli --git-ref <sha>
dart pub global activate --source git \
  https://github.com/Milestones-Media-Group-LLC/bullseye.git \
  --git-path packages/bullseye_mcp --git-ref <sha>
```

Then use `bullseye map|findings|brief .` and `bullseye_mcp` (in `mcp.json`).
Put `$HOME/.pub-cache/bin` on `PATH`.

## 3. Hygiene

- `.gitignore`: `.bullseye/`, `pubspec_overrides.yaml`.
- Scan scope: `bullseye.yaml` (`exclude`, `useGitignore`) and `.bullseyeignore`
  once the pinned ref includes BE-505.
- Private repo in CI: authenticate git for `github.com/Milestones-Media-Group-LLC`
  before `pub get`, `pub global activate` and `dart analyze` (shared action
  `gitops/actions/bullseye-setup`). Fork and Dependabot PRs get no secrets.

## Local development

- Real pub deps (`facetd`, ...): gitignored `pubspec_overrides.yaml` with
  `path:` entries to sibling checkouts.
- Plugin: `analysis_options.yaml` cannot be overridden by pub; temporarily switch
  the entry to `path: ../bullseye/packages/bullseye_plugin` and do not commit it.
- CLI/MCP: `dart pub global activate --source path ../bullseye/packages/bullseye_cli`.
