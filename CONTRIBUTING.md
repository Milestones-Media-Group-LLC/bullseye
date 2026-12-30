# Contributing to `bullseye`

Thank you for contributing!

## Branch & PR Flow

- Target **`integration`** for all feature, fix, docs, and chore pull requests.
- `main` accepts only promotion PRs from `integration` (or hotfix branches).
- `integration` uses linear rebase history; `main` uses merge commits.
- External pull requests require maintainer review before merging (enforced by
  `pr-policy.yml`).

## Before Opening a PR

Run the workspace verification gate from the repository root:

```sh
dart pub get
dart run melos bootstrap
dart run tool/sync_version.dart --check
dart run melos run build
dart run melos run analyze
dart run melos run test
```
