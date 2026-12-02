# BE-203 — Shared policy disposition

Refs #20. Depends on merged BE-201 and BE-202. The raw Finding (or legacy Hit)
is retained; PolicyDecision carries a sealed reporting disposition: eligible with
effective severity, suppressed by rule ID, or unavailable in the supplied context.
Scope eligibility comes before suppression; workspace-only rules are unavailable
in file-only analysis. Unknown legacy Hit IDs remain reportable in workspace
mode for compatibility with third-party plugins, but are unavailable in file-only
mode unless their scope is registered. Unknown configuration IDs are valid and
can be inspected separately from malformed policy, which fails explicitly.

PolicySnapshot is a request-local immutable read of explicitly authorized root
and selected relative paths. Root policy applies to descendants; deeper policy
overrides individual severity keys and adds disabled IDs. Suppression wins over
severity, and the current JSON grammar has no re-enable operation. Directory
hits (e.g. Melos members) use trailing slash; "." represents the root. No parent
search outside the root; no descendant symlink directories or linked policy files.
The explicit root is canonicalized; the caller is responsible for authorizing it.
Filesystem checks are not an OS sandbox or race-proof under hostile concurrent
filesystem mutation. Missing descendant directories fail rather than escaping.
Only directories relevant to requested source/hit paths are inspected, not all
unrelated workspace directories. Policies are refreshed per scan; parse caching
does not cache policy. Legacy RulePolicy const construction remains supported.

mapDirectory retains raw decisions and unknown configured IDs on ProjectMap;
Graph still contains only effective legacy Hits with unchanged schema v2 and v1
read defaults. Existing hit ordering is preserved; traversal and policy lookup
are deterministic for identical inputs. No raw findings or suppressed evidence
are added to legacy exported JSON. Native integration must call the same
eligibility/projection API and explicitly report native severity constraints;
no native adapter source is changed here (BE-301/302 belong to Grok).
No new dependencies or Flutter runtime in core. Tests authored but not locally
executed by ChatGPT. Actual analyzer parity remains a downstream validation gate.
