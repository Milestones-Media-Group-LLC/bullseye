# Bullseye development roadmap

[Live roadmap issue #8](https://github.com/Milestones-Media-Group-LLC/bullseye/issues/8) is the source of truth for issue status, dependencies and acceptance criteria. This document records the phase structure, not a second task tracker. Refresh main and the issue list before work.

## Epics

| Epic | Issue | Lead | Priority |
| --- | --- | --- | --- |
| BE-100 Baseline and validation infrastructure | [#9](https://github.com/Milestones-Media-Group-LLC/bullseye/issues/9) | grok | P0 |
| BE-200 Canonical analysis contract and shared policy | [#10](https://github.com/Milestones-Media-Group-LLC/bullseye/issues/10) | chatgpt | P0 |
| BE-300 Native analyzer integration | [#11](https://github.com/Milestones-Media-Group-LLC/bullseye/issues/11) | grok | P0 |
| BE-400 CLI, MCP and CI delivery | [#12](https://github.com/Milestones-Media-Group-LLC/bullseye/issues/12) | chatgpt | P1 |
| BE-500 Rule precision and empirical benchmarks | [#13](https://github.com/Milestones-Media-Group-LLC/bullseye/issues/13) | grok | P1 |
| BE-600 Semantic graph, incremental analysis and change review | [#14](https://github.com/Milestones-Media-Group-LLC/bullseye/issues/14) | shared | P2 |
| BE-700 Release readiness and distribution | [#15](https://github.com/Milestones-Media-Group-LLC/bullseye/issues/15) | shared | P2 |

Start with #16 (Grok baseline). #34 (maintainer licensing decision with ChatGPT support) can proceed independently. The shared contract #18–#20 follows baseline capture; #21 validates the exact PR SHA before approval. #22–#24 integrate the native analyzer after the shared contract lands. #25–#27 and #28–#30 deliver CLI/MCP/CI and precision/benchmarks. #31–#33 and #35–#36 follow their dependencies. The existing route-board PR #7 is separate.

## References

- [Shared analysis contract](analysis-contract.md)
- [Collaboration and label routing](collaboration.md)
- [ChatGPT handoff](chatgpt-handoff.md)
- [Grok handoff](grok-handoff.md)

The handoffs preserve their historical audit baseline; current repository and issue state supersedes historical status. `agent:antigravity` is enabled by maintainer authorization (@jlambright, 2026-12-04) for coordinated roadmap tasks and downstream dogfooding fixes (see [collaboration rules](collaboration.md)).

## Board

Provision the private organization project with `bash scripts/bootstrap-project.sh` from a checkout using authenticated GitHub CLI and organization Projects write permission. Use `--populate-fields` only to initialize or explicitly refresh routing fields. Use `--labels-only` to provision label vocabulary without creating a project. Existing issues are imported, not recreated. Configure Status options and views in the Projects UI. No repository visibility change, no direct main commits, no autonomous merges.
