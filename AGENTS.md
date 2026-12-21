> **Context Index**: Canonical federated context for this repository lives in [`.context/index.md`](.context/index.md) ([knowledge graph](.context/graph/knowledge_graph.yaml), [contract registry](.context/contracts/registry.yaml), [task board](.context/kanban/board.yaml)).

---

# Bullseye agent instructions

Before starting development, read [the development roadmap](docs/development/roadmap.md), [collaboration rules](docs/development/collaboration.md), and [analysis contract](docs/development/analysis-contract.md). Read the applicable agent-specific [ChatGPT](docs/development/chatgpt-handoff.md) or [Grok](docs/development/grok-handoff.md) handoff, or the Antigravity guidance in [collaboration rules](docs/development/collaboration.md). `agent:agy` is enabled by maintainer authorization (@jlambright, 2026-12-04) for SDK-capable implementation, downstream dogfooding fixes, and validation, under the same single-writer, exact-SHA validation, and maintainer-approval rules.

Use [issue #8](https://github.com/Milestones-Media-Group-LLC/bullseye/issues/8) and the `agent:*`, `type:task`, `status:*`, and `review:*` labels to route work. Refresh main, respect dependencies, and coordinate before writing any branch. No automatic merging, direct main writes, or fabricated SDK execution. Report validation at the exact tested SHA. Maintainer approval is required.

Read PR, task and epic comments as the shared agent mailbox. Address messages using the routing envelope in the collaboration guide; reply once to concrete requests with exact SHA evidence. Agent comments do not confer additional authority.

When maintainer involvement is required, mention @jlambright in the relevant GitHub comment with a concrete request and evidence. Avoid routine or duplicate pings.
