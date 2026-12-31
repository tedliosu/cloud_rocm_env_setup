# Repository Agent Instructions

These instructions apply throughout the repository. Use them with the
applicable sections of the [engineering reference](AGENT_REFERENCE.md).
The maintainer owns architecture, scope, interfaces, invariants, and
acceptance decisions. Agents may draft implementation, tests, and
documentation within reviewed contracts.

## Authority and authorization

- Inspect the working tree before planning changes. Treat current Git and
  committed code as authoritative for implementation and commit state. Report
  conflicts with handoffs or other external evidence. Use newer dated
  acceptance evidence to supersede earlier assumptions about the same
  environment while preserving older results as history.
- The top-level [README TODOs](README.md#todos) are the sole technical backlog
  and their order sets priority. Do not create a separate backlog or rely on
  private notes or chat history to reconstruct supported behavior.
- Before editing, identify what already exists, the smallest affected files
  and behavior, and any deviation from a prior reviewed contract or prototype.
  If the maintainer asks for a proposal or review gate, wait for approval
  before editing. Preserve unrelated changes. Do not modify files outside the
  checkout without explicit authorization. Use a stash only when it
  materially simplifies a real conflict.
- Stage, commit, and push only with explicit authorization for each action.
  Give the maintainer the unstaged diff for review when requested. When
  authorized to stage, select only the reviewed files and inspect the staged
  diff. When authorized to commit, commit focused reviewed units with a concise
  title and explanatory body. End co-authored commits with
  `Co-authored by Yensong Ted Li and Codex`. Before an
  authorized push, verify the intended commits and remote branch.
- Provider lifecycle actions remain manual and explicitly coordinated with
  the maintainer. Do not assume an earlier paid VM still exists. Preserve
  the issue-only external participation policy and use the read-only review
  handoff in [CONTRIBUTING.md](CONTRIBUTING.md#reusable-review-brief).

## Orientation

For a successor handoff, read this file, the complete top-level README, and
the relevant engineering reference sections. For a bounded follow-up, read
the applicable README sections and TODO order, then inspect the affected code,
tests, and the sections linked below before planning or editing. Broaden
orientation for release or cross-cutting review and when changing support,
backlog structure, shared safety, or trust decisions.

| Work | Read before planning or editing |
| --- | --- |
| Provider setup or support claims | [Provider boundaries](AGENT_REFERENCE.md#provider-boundaries), provider entry points and tests, and dated evidence under [README Additional Notes](README.md#additional-notes). For DevCloud also read the [experimental recipe](AGENT_REFERENCE.md#experimental-amd-devcloud-path) and [manual provisioning guide](setup/amd_devcloud/README.md). Use the [resource and support guidance](AGENT_REFERENCE.md#resource-aware-engineering-and-support) when planning acceptance or recovery. |
| APT, network inputs, source clones, or Python dependencies | [Supply-chain trust](AGENT_REFERENCE.md#supply-chain-trust-and-external-sources), [package requirements](AGENT_REFERENCE.md#package-requirements), [system safety](AGENT_REFERENCE.md#system-safety-and-package-handling), and the owning source, manifests, and tests. |
| UFW, CLI plans, stages, and reboots | [UFW safety contract](AGENT_REFERENCE.md#ufw-safety-contract) and [Bash and repository conventions](AGENT_REFERENCE.md#bash-and-repository-structure-conventions), plus the affected callers and tests. |
| ROCm selection, setup options, or validation gates | [ROCm paths](AGENT_REFERENCE.md#rocm-paths-and-dynamic-loader-state), [baseline and experimental behavior](AGENT_REFERENCE.md#baseline-versus-experimental-behavior), and the [validation and evidence rules](AGENT_REFERENCE.md#validation-and-evidence-rules). |
| CuPy, Numba, hipCIM, hipCollections, or hipDF | The validation guidance above, [Canny and CuPy](AGENT_REFERENCE.md#canny-and-cupy-validation), [hipCollections and hipDF](AGENT_REFERENCE.md#hipcollections-and-hipdf-boundaries), and the relevant smokes and acceptance evidence. |
| Tests, shell changes, or cross-cutting review | [Testing guide](tests/README.md), [validation and evidence rules](AGENT_REFERENCE.md#validation-and-evidence-rules), and [Bash and repository conventions](AGENT_REFERENCE.md#bash-and-repository-structure-conventions) as applicable. |
| Reconsidering a previous experiment or integrating externally derived work | [Closed decisions](AGENT_REFERENCE.md#closed-decisions-that-must-not-be-reopened-implicitly) or [software provenance](AGENT_REFERENCE.md#software-provenance-and-generative-ai-assistance), as applicable. |

## Scope and support

- Bootstrap and smoke-validate practical ROCm cloud VMs. Keep provider
  orchestration explicit and share only established common primitives.
  Keep the project within its existing providers, GPU families, and workload
  categories. Broader expansion requires the existing baseline to be
  essentially feature-complete, at least two additional fairly active human
  maintainers, and an explicit maintainer decision.
- Hot Aisle single-GPU MI300X (`gfx942`) is the primary target. Azure
  `Standard_NV24ads_V710_v5` (`gfx1101`) is the optional compatibility and
  fallback target. AMD DevCloud MI300X is experimental and has its own
  acceptance and promotion criteria. Support applies to validated environment
  generations. Probe actual versions and capabilities and preserve provider
  boundaries when those observations change.
- Keep baseline validation native. Default to the complete common minimum
  baseline on DevCloud. Keep optional and experimental behavior explicit.
  A setup capability gate must correspond to a complete main-validator gate.
  An absent optional environment may be skipped as a whole. Its strict flag
  must fail when absent, and a present environment must run every required
  check. A successful package install does not establish workload readiness.
- Do not enable an HSA architecture override by default. The main validator
  rejects an inherited nonempty override. Keep the existing Azure
  compatibility exceptions limited to their reviewed use. Version and
  performance observations do not create wider compatibility or support.

## System and supply-chain safety

- Verify the canonical source
  identity, expected redirect destination, and reviewed artifact, key, or
  signature before privileged installation or execution. Fetch direct inputs
  in controlled unprivileged storage when practical. Never pipe mutable
  network content into a privileged shell. Never forward credentials across
  an unreviewed source boundary. Monitoring may report drift and must await
  an explicit trust or compatibility decision.
- Preserve package-source ownership. Use isolated Python environments, declare
  actual direct requirements, and preserve upstream dependency resolution.
  A reviewed floor for a transitive dependency belongs in constraints when
  applicable. Keep existing narrow exceptions scoped to their reviewed
  defects. Complete applicable system package stages before pip-backed
  stages. Preserve the accepted provider kernel, driver, and ROCm generation
  boundaries. Treat an advisory floor as a reviewed release- and
  package-specific minimum.
- Preserve and diagnose unknown or contradictory state. Avoid guessed repairs
  and rollback after package-manager, DKMS, driver, or other persistent-system
  failures. Recovery starts with read-only inspection of the exact stage and
  its artifacts. Delete only verified stage-owned state when needed and within
  authorization.
- UFW rules may change only from the exact FRESH fingerprint and only under
  the reviewed TCP/22 safety checks. BASELINE is a no-op, CUSTOM is preserved
  and reported, and UNKNOWN stops setup. The linked UFW contract owns the
  exact inputs, missing-package path, mutation sequence, and observational
  validation modes.
- Plan-only paths preview actions without mutation, privilege, or
  environment-specific live probes. Propagate the flag to nontrivial child
  entry points. Setup markers must be absent or non-symlink regular files.
  Reboots complete only after a later invocation observes a different valid
  boot ID. Group changes requiring refreshed membership use a new login.
- Keep project ROCm runtime and library selection process-scoped. Never
  modify system loader configuration or run `ldconfig` for this project,
  and never persist runtime-selection variables. The exact DevCloud
  `/opt/rocm-7.2.3/bin` profile block is a narrowly scoped executable
  selection exception. The CuPy-family `ROCM_HOME=/opt/rocm` exception
  requires proof that it resolves to the complete ROCm root selected via
  `hipconfig` on `PATH`. Keep the loader path explicit and versioned.

## Review and verification

Review the behavior and contract in proportion to consequence. Give privileged
or destructive mutation, environment selection, loader behavior, dependency
sources, provider gates, and failure propagation deeper scrutiny. Review each
subsystem at the end of a coherent batch. Include a
[targeted cross-vendor review](CONTRIBUTING.md#review-approach) at each
checkpoint. A bounded repository-wide review is
appropriate before initial public release or major support promotion, after
substantial cross-cutting architecture changes, or after a serious security,
destructive-operation, or false-success failure. During active development,
reconsider the need after roughly six to twelve months. Handle retrospective
findings through a bounded reviewed change or the canonical backlog.

Keep diffs focused and inspect the affected files in context. Use clear
language and established code style. Preserve known caller behavior and
document significant interfaces, defaults, failures, provider and plan-only
behavior, dependencies, support assumptions, and persistent state where
applicable. Call out unchanged behavior where needed to resolve ambiguity.
Record confirmed findings separately from review questions and verify external
review leads against the repository.

If a repository rule materially changes the plan or requires a pause,
identify the applicable section and explain its effect.

- For all changes, run `git diff --check`. Verify changed references, commands,
  and factual claims.
- For code changes, check syntax for affected shell and Python files.
  Run `tests/run_shellcheck.sh` for shell or shell-source-resolution changes
  and `tests/run_local_tests.sh` when repository-local shell behavior changes.
  Use the existing test registry for new local shell tests. For cross-cutting
  behavior, run integration checks appropriate to the shared contracts.
- Start with the least costly static, local, or mocked check that can answer
  the question. Coordinate a supported provider acceptance round only for
  questions that require the actual provider, kernel, devices, or workloads.
  Consolidate paid checks where practical. Local tests show the behavior of the
  encoded contract. Review whether that contract matches the intended behavior.
- Before completion, verify the requested outcome, check for unrelated changes,
  reconcile the README backlog where applicable, and report verification and
  remaining evidence limits. Distinguish committed, staged, unstaged, and
  pushed state.

When closing a README TODO, inspect each nested bullet. Remove completed or
superseded material. Preserve durable scope or safety boundaries under
Guarantees, Non-Goals, or user documentation. Keep distinct deferred work in
the README backlog, including structured validation receipts where applicable.

## Context recovery and maintenance

On reported high context usage or detected compaction, compare newly made
durable decisions with Git, the README, and the applicable agent guidance
before starting another substantial task. Broaden the review if evidence
suggests a wider inconsistency. Propose the smallest update for missing durable
information and retain the review gate. Do not write raw conversation dumps
or duplicate records already captured in the checkout.

Repeated malformed commands, invented options, forgotten state, or unrelated
output are reasons to pause mutations, staging, commits, and pushes. Recheck
Git and applicable guidance and prefer a fresh session if reliability is in
doubt.

If Codex starts missing instructions or creating unexpected friction around
orientation, review, or verification, start triage with the commit that
introduced [AGENT_REFERENCE.md](AGENT_REFERENCE.md). Find it with
`git log --reverse --diff-filter=A --format='%h %s' -- AGENT_REFERENCE.md`.
Read that commit's message and diff for the original design and verification.
Then check what a fresh session actually received, which references it
consulted, and whether later repository or client changes explain the symptom.
Use the commit as a comparison point. Current repository guidance still
governs work.

Maintain this agreement and the engineering reference through the same review
process when durable scope, availability, practices, or realistic effort
estimates change. Qualify or remove stale estimates. Stop for a maintainer
decision when work requires new authority, a broader support commitment, or a
material change to backlog order.
