# Agent collaboration and work routing

Issue labels are the routing source of truth. These are not GitHub user assignees, authentication identities, or automatic execution triggers. The maintainer authorizes work, reviews and merges; labels alone do not grant authority.

| Label | Meaning |
| --- | --- |
| `agent:chatgpt` | ChatGPT implementation lead; architecture, shared core, CLI/MCP, static review |
| `agent:grok` | Grok implementation or runtime-validation lead; actual Dart execution where available |
| `agent:antigravity` | Reserved for future Antigravity implementation ownership |
| `agent:shared` | Requires explicit coordination; appoint one writer before implementation |
| `agent:maintainer` | Maintainer decision or ownership |
| `review:chatgpt`, `review:grok`, `review:antigravity` | Independent review routing, not merge authority |
| `collaboration:shared` | Cross-agent input needed; the primary agent label still determines lead |
| `type:roadmap`, `type:epic`, `type:task` | Issue hierarchy |
| `epic:BE-100` through `epic:BE-700` | Epic membership |
| `priority:p0`, `priority:p1`, `priority:p2` | Critical path, next delivery, later roadmap |
| `status:backlog`, `status:ready`, `status:in-progress`, `status:validation`, `status:review`, `status:done` | Task workflow (one status at a time) |

Exactly one primary agent label per backlog item. Review labels can coexist. Ownership transfer requires maintainer approval or explicitly authorized coordination: replace only the prior agent label, update the issue's written owner, and sync the project Workstream field if present. Do not assign tasks to Antigravity until capabilities and scope are verified. No agent may claim execution it has not performed.

## Work selection

Read [the live roadmap](https://github.com/Milestones-Media-Group-LLC/bullseye/issues/8), refresh main and open PRs, then filter on your agent and `type:task`. Start only ready, unblocked issues that the maintainer authorizes. If a predecessor is open, review or plan without starting conflicting implementation. Before starting, comment with issue, branch, baseline SHA, scope and validation plan; replace the status label with `status:in-progress`. One writer per branch. Use `feat/be-<id>-<topic>` or `fix/be-<id>-<topic>` for new branches; coordinate existing handoff branches rather than rename them.

After implementation, record exact head SHA, commands, outcomes, environment, artifacts, untested limitations and reviewer. Move to validation, then review. Only the maintainer approves merges; use `Closes #N` only when the PR satisfies all issue criteria. After merge update the issue and dependent readiness, epic checklist, and board where available. No fabricated execution. ChatGPT does not have local Dart SDK access; Grok (or another explicitly confirmed SDK-capable executor) must run real validation. Green CI does not replace external analyzer activation, correctness evidence, or independent review.

## GitHub filters

- [ChatGPT tasks](https://github.com/Milestones-Media-Group-LLC/bullseye/issues?q=is%3Aissue+is%3Aopen+label%3Aagent%3Achatgpt+label%3Atype%3Atask)
- [Grok tasks](https://github.com/Milestones-Media-Group-LLC/bullseye/issues?q=is%3Aissue+is%3Aopen+label%3Aagent%3Agrok+label%3Atype%3Atask)
- [Antigravity tasks](https://github.com/Milestones-Media-Group-LLC/bullseye/issues?q=is%3Aissue+is%3Aopen+label%3Aagent%3Aantigravity+label%3Atype%3Atask)
- [Ready tasks](https://github.com/Milestones-Media-Group-LLC/bullseye/issues?q=is%3Aissue+is%3Aopen+label%3Astatus%3Aready+label%3Atype%3Atask)

The Projects board is a visualization of existing issues, not an alternate authority. Keep fields synchronized manually or through approved tooling. Status is not inferred from agent labels.
