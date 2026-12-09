# Repository Agent Instructions

These instructions apply to the entire repository. They are intended to remain
useful even when no prior conversation or external recovery context is
available.

## Sources of truth and context recovery

1. Read this file and the complete top-level `README.md` before planning work.
2. Treat the current Git repository as authoritative for implementation and
   commit state. Historical conversation summaries describe intent, not proof
   that a change was applied.
3. Treat the organized `README.md` TODO section as the single canonical
   technical backlog and its ordering as the current priority order.
4. Do not create `TODO.md`, maintain a parallel backlog in another file, or
   rely on chat memory as the only record of open work.
5. External recovery notes, acceptance evidence, and conversations may be
   supplied by the maintainer, but the repository must not require files
   outside the checkout to understand its supported behavior or current
   backlog.
6. If external context conflicts with committed code, report the discrepancy.
   Do not silently assume the external description was implemented.
7. Newer dated acceptance evidence supersedes older planning assumptions about
   the same environment or decision. Preserve version-specific findings as
   historical evidence rather than permanent project requirements.

`AGENTS.md` is a maintained working agreement, not an immutable historical
record. Update it through the same review and approval workflow when durable
scope decisions, realistic effort estimates, maintainer availability
constraints, or repository practices materially change. Treat estimates as
planning aids rather than commitments, and qualify or remove them when they
become stale. Such updates must not create a parallel technical backlog or
silently override current committed behavior.

When removing a completed README TODO, inspect every nested bullet first and
classify it as one of the following:

- completed implementation or documentation that can be removed from the
  active backlog;
- a durable scope or safety boundary that belongs in `Guarantees`,
  `Non-Goals`, or user documentation;
- a separate deferred task that must remain in the backlog;
- wording superseded by a later decision that should be removed.

Do not let completing a parent TODO accidentally delete the repository's only
reference to separate future work. Structured validation receipts and the
general firewall-management non-goal are examples of information that was
preserved this way.

## Context-compaction durability

Agents may not have reliable access to the client's live context-usage counter
or exact compaction threshold. When the maintainer reports high context usage,
or when an agent detects that conversation compaction has occurred, audit newly
established durable decisions against current Git, `README.md`, and `AGENTS.md`
before beginning the next substantial task.

Context pressure alone does not authorize repository edits. If durable
information is missing, propose the smallest appropriate README or AGENTS
change and preserve the normal review and approval gate. Do not create raw
conversation dumps, parallel backlogs, or speculative TODOs merely to preserve
chat context. Do not rewrite information that Git or existing documentation
already records adequately.

Repeated malformed commands, invented options, forgotten recent state, or
unrelated output are session-health warnings. Stop before further mutations,
staging, commits, or pushes, recheck the repository state and governing
documentation, and prefer continuing in a fresh session.

## Implementation and review model

The maintainer owns the architecture, support boundaries, semantics,
interfaces, invariants, and acceptance or rejection decisions. Agents may
draft substantial implementation, tests, and documentation within those
reviewed contracts. This is a contract-first delegated implementation model,
not authorization for agents to turn local implementation convenience into
project policy.

Review is risk-weighted. Understand each subsystem well enough to judge its
purpose, structure, interfaces, and contracts; inspect implementation details
selectively according to their consequences. Privileged or destructive system
mutation, failure propagation, support-policy changes, environment selection,
dynamic-loader behavior, provider gating, and changes that can silently alter
execution or testability require deeper scrutiny. Lower-risk plumbing may rely
more heavily on clear interfaces, focused tests, and behavioral summaries.
Do not optimize the workflow merely for code-generation speed when architecture,
semantics, policy consistency, or documentation coherence are the real
bottleneck.

Passing tests are evidence about the contract encoded by those tests, not proof
that the contract is correct. Treat invariants inferred or proposed by an agent
as reviewable proposals even when they make operational assumptions explicit
and improve test coverage. Periodically ask whether the implementation still
matches the intended meaning of the project and whether the repository still
tells one coherent story.

These standards apply to existing as well as new work. Do not respond with an
undirected rewrite of historical code. When a retrospective audit finds a
concrete policy, safety, auditability, or coherence problem, describe its
impact and handle it as a bounded reviewed change or preserve it in the README
backlog.

Use layered, event-triggered review rather than treating every change as a
repository-wide audit or relying on one permanent global review:

- Review each nontrivial change in proportion to its risk. Privileged mutation,
  destructive behavior, failure propagation, environment selection, provider
  gating, validation semantics, dependency sources, and support claims require
  especially careful review.
- Review a subsystem at the end of a coherent setup, validation, dependency,
  or documentation batch when cross-file behavior can be judged together.
- Perform a bounded repository-wide review before an initial public release or
  major support promotion, after a substantial cross-cutting architectural
  change, or after a serious security, destructive-operation, or false-success
  failure. If development remains active without one of those triggers,
  reconsider whether another global review is useful after roughly six to
  twelve months; a quiet interval does not require a ceremonial reread.
- Keep provider acceptance separate from general code review. Schedule paid
  cloud testing only when the remaining acceptance question requires that
  provider, and consolidate those questions into one coordinated round.

External participation is review-only unless the maintainer explicitly changes
the contribution model. Issues may report findings, but pull requests are not
currently accepted because arbitrary external diffs would create unbounded
review load. Use `CONTRIBUTING.md` as the public reporting policy and reusable
review handoff for people and independent AI-assisted tools. Ask reviewers to
work from an immutable commit or tag, remain read-only, cite exact evidence,
separate confirmed findings from questions, and report findings before
proposing implementation. Independent model output is a source of leads, not
proof, and must be checked against repository contracts and observed behavior.

## Software provenance and generative-AI assistance

Treat software provenance according to concrete risk rather than assuming that
generative-AI output is either automatically clean-room or automatically
contaminated. Do not initiate a broad forensic audit of historical assisted
commits without a specific reason. Trivial boilerplate, ordinary shell
plumbing, standard API use, and obvious implementations normally warrant less
scrutiny than large or distinctive blocks accepted substantially verbatim,
unusual algorithms, suspiciously specific comments or identifiers, license
headers, or output that appears closely tied to a particular third-party
tutorial, repository, or implementation.

If proposed code cites or appears derived from a specific external
implementation, flag that before integration. Prefer implementation from
reviewed requirements, primary API or platform documentation, and independently
understood behavior instead of cosmetically rewriting possibly copied code. Do
not add third-party license headers or copied comments unless the actual source
and licensing situation requires them.

Preserve Git chronology, validation and acceptance evidence, benchmarks,
design decisions, and other evidence of human review and engineering. Note
substantial agent assistance prospectively in commits or lightweight
development documentation when useful, using the repository's established
co-author practice where applicable. Such disclosure improves transparency but
is not proof of
originality, complete provenance, or license compliance. Do not catastrophize
all agent-touched code as contaminated.

## Supply-chain trust and external sources

Bootstrap automation is security-sensitive because it fetches software,
changes package and signing configuration, installs persistent system state,
and may run unattended with elevated privileges. Use this rule throughout the
repository:

> Discovery may be fuzzy; execution must be exact.

Search results, documentation, people, and agents may identify candidate
sources. Before repository-owned automation installs or executes anything,
make the trust decision explicit and proportionate to the artifact's
privilege, persistence, and reproducibility role.

- Prefer the canonical vendor domain and repository location documented by
  the expected upstream. Compare parsed origins and repository identities, not
  visual similarity, branding, filenames, package names, page appearance, or
  search ranking. Treat look-alike domains, homoglyphs, misleading subdomains,
  unexpected TLDs, alternate origins, and mirrors as untrusted until reviewed.
- When a fetch follows redirects, include the effective destination in the
  provenance contract. Reject unexpected destination drift. Never forward
  credentials, tokens, cookies, SSH material, or authorization headers across
  an unreviewed source boundary.
- Keep transport integrity distinct from artifact provenance. HTTPS is
  required for direct web fetches unless a reviewed protocol-specific reason
  says otherwise, but TLS does not prove that an origin, maintainer account,
  release pipeline, or artifact is uncompromised. A checksum from the same
  mutable origin detects corruption but gives weaker evidence against origin
  compromise.
- Use the strongest practical upstream verification that this project can
  maintain: package or repository signing, detached signatures and established
  keys, immutable release identities, independently authenticated digests or
  attestations, or exact repository-recorded hashes. State only the guarantee
  that the selected mechanism actually provides.
- For privileged or reproducibility-sensitive inputs, record the exact
  version, expected origin, asset name, and digest, signature, or key identity
  where practical. Treat these as reviewed receipts for one validated
  generation, not permanent vendor promises. Key rotation, moved feeds,
  changed origins, and new artifacts require deliberate review rather than
  automatic acceptance.
- Never pipe mutable network content directly into a privileged shell. When an
  upstream primarily offers a shell installer, fetch the exact content to a
  controlled local path, validate the source and available provenance, record
  or inspect the selected artifact where practical, and only then execute the
  local copy. This is a stricter repository trust boundary, not a claim that an
  upstream convenience installer is inherently malicious.
- Give artifacts that change system trust or persistent machine state stronger
  scrutiny. Repository bootstrap packages, signing keys, kernel or module
  packages, bootloader or firmware changes, privileged installers, services,
  and root-executed release assets should be downloaded without privilege when
  practical, validated in controlled temporary storage, and elevated only
  after the checks pass. Discovery or successful download alone never grants
  privilege.
- Package identity includes its source. Preserve provider, distribution, AMD,
  Python-index, and repository ownership boundaries. If a name is available
  from multiple indexes or repositories, prevent an unexpected source from
  silently satisfying a direct project requirement without bypassing ordinary
  upstream dependency metadata or inventing a custom resolver.
- For cloned repositories and repository-hosted assets, constrain the expected
  hosting service, owner or organization, repository path, and immutable tag or
  commit when privilege or reproducibility warrants it. A similarly named
  repository or organization is not interchangeable with the reviewed source.
- Do not make vendoring the default. A justified vendored snapshot still owns
  provenance, licensing and notices, vulnerability and update tracking,
  staleness, repository size, and long-term maintenance. Use it only for a
  strong bounded reason such as a small stable dependency, critical
  reproducibility, unsuitable distribution, or an unacceptable upstream trust
  model.
- Keep diagnostic and convenience tools optional. Prefer distribution or
  vendor repositories where practical; otherwise require source-appropriate
  explicit versions and checks. Skip an optional tool when its provenance
  cannot be established rather than weakening the bootstrap boundary.

Security-oriented unit and smoke tests validate the repository's encoded
checks and failure behavior under modeled conditions. They do not prove
external authenticity, transport integrity, upstream compromise resistance,
threat-model completeness, or overall system security. Keep individual test
names and comments focused on their exact contract instead of repeating this
disclaimer.

Use a small number of deterministic, high-signal automated checks for selected
security-sensitive direct upstreams. Such automation may collect and report
release, origin, redirect, key, digest, or asset drift, but must not bless new
trust metadata automatically. Agents may summarize or triage deterministic
results; they are not a root of trust. Bound schedules and notifications so
actionable changes receive attention instead of creating routine alert noise.

Apply the resource-awareness policy here too. Begin with the least expensive
check that can answer the security question, and do not assume enterprise
tooling, deep security expertise, spare systems, repeated large downloads, or
unlimited investigation time. This does not weaken essential trust checks or
turn the repository into a package manager, attestation service, SIEM, or
general supply-chain framework.

## Project contract

This repository bootstraps and smoke-validates practical ROCm cloud VMs for
ML and GPGPU development. It should answer whether a supported environment can
run the repository's small HIP, PyTorch, CuPy, Triton, ComfyUI, and selected
optional validation paths without obvious stack breakage.

Keep the repository narrow:

- It is a VM bootstrap and smoke-validation project.
- It is not production infrastructure as code.
- It is not a general cloud orchestrator.
- It is not a benchmark framework.
- It is not a downstream ROCm distribution or compatibility solver.
- It does not promise support for every ROCm release, GPU architecture, or
  package combination.
- It does not bundle the application projects named as supported workloads.

The maintainer has limited bandwidth while completing a master's program.
Prefer the smallest reproducible change that improves setup, validation,
diagnostics, or documentation. If a change begins turning into its own
subsystem, stop and reconsider its scope.

### Resource-aware engineering and support

Account for practical limits on hardware access, cloud-compute budgets,
network bandwidth, technical expertise, time, and access to recovery or
diagnostic equipment. These constraints may affect maintainers, reviewers,
issue reporters, and end users; do not assume that someone can keep spare
hardware, retain a paid VM, repeat a large download, redeploy an expensive
environment, or perform exhaustive matrix testing merely to receive help or
provide useful evidence.

Prefer the least expensive, reversible, and narrowly scoped investigation,
validation, troubleshooting, or recovery step that can answer the current
question safely. Use static inspection, existing evidence, local checks,
mocks, read-only probes, and preservation of current state before escalating
to paid provider runs, destructive recovery, broad reinstalls, or lengthy
experiments. Consolidate questions that genuinely require scarce hardware or
paid cloud access into a coherent round.

State which checks are essential for safety or a support claim and which are
optional diagnostics, deeper validation, or useful follow-up. Accept bounded
findings with clearly disclosed evidence limits; missing access to unrelated
hardware or optional diagnostics is not by itself grounds to discard an
otherwise useful report. This principle does not weaken required safety
checks, correctness or evidence standards, provider acceptance boundaries, or
maintainer discretion, and it creates no new platform or support obligation.

Decline requests for entirely new cloud providers, GPU-platform families, or
fundamentally new workload categories while the existing baseline is completed
and stabilized. Bugs, regressions, documentation fixes, compatibility reports,
and improvements within existing scope remain welcome. The already-planned
experimental AMD DevCloud path remains in scope.

Keep this scope freeze until the existing baseline is essentially
feature-complete. Reopening broader expansion also requires at least two
additional fairly active human maintainers and an explicit maintainer decision.
That staffing prerequisite does not automatically authorize expansion.

Useful runtime targets are approximately:

- baseline setup plus validation: around 20 minutes on a healthy VM;
- setup with optional components plus validation: preferably no more than
  around 40 minutes;
- validation on an already provisioned VM: approximately 3 to 5 minutes.

These are rough planning targets, not performance guarantees.

For pip-installed packages, explicitly declare every dependency imported or
directly required by the repository's adopted workloads, including established
compatibility ranges or pins. Use the ordinary resolver and preserve dependency
metadata supplied by upstream wheels for dependencies that are only transitive.
Use isolated environments rather than `--break-system-packages` or equivalent
package-manager bypasses. When a reviewed security floor applies only if a
transitive package is present, prefer a constraints input over making that
package an artificial direct workload requirement; do not create a general
security constraints file without concrete affected packages and versions.
Do not use `--no-deps`, manually mirror transitive requirements, or otherwise
custom-resolve an environment merely to make package sources or versions look
more explicit. An exception requires a reviewed concrete defect such as a known
ABI dependency omitted from wheel metadata; the existing TorchCodec handling is
one such narrow case. Do not invent additional version pins or ranges for
Python packages without a demonstrated compatibility, ABI, reproducibility, or
similarly concrete reason while a broader cross-project pin policy remains
undecided.

## Provider boundaries

### Supported environments

The supported cloud environments are:

- Hot Aisle single-GPU MI300X, `gfx942`, as the primary high-throughput target;
- Azure `Standard_NV24ads_V710_v5`, Radeon Pro V710 MxGPU, `gfx1101`, as an
  optional compatibility and fallback target.

Keep provider orchestration explicit in the corresponding setup scripts.
Share only boring primitives through common utility files. Do not replace the
provider scripts with a generic multi-cloud framework.

When documenting manual provider-side provisioning, prefer one CLI path as
canonical when practical because it is searchable, copyable, and reviewable.
GUI or TUI instructions may be optional convenience guidance, but do not
maintain two equally authoritative provisioning workflows without a
demonstrated user need.

Cloud images change. Probe the actual OS, kernel, ROCm path, driver, GPU
architecture, and relevant package versions. Do not turn an observed image
version into a permanent cross-provider assumption. Unknown but plausible
provider versions should normally be reported and validated rather than
automatically downgraded.

Support applies to validated environment generations. Reporting and validating
an unknown generation does not commit the project to adopting or maintaining
it. A provider migration is maintenance within existing scope, but does not
obligate support for both old and new generations simultaneously. If they
require materially divergent bootstrap logic, prefer one validated generation
and explicitly reject, retire, or suspend support for the other instead of
building a multi-generation compatibility subsystem. If provisioning cannot
reliably select a supported generation, describe the provider as transitional
or not reliably supported until that changes.

Do not encode a permanently moving "latest kernel" requirement. When a
verified advisory materially affects a selected provider generation, record a
release- and package-specific minimum fixed kernel and require the running
kernel to satisfy it before making the affected validation or support claim.
Then validate that security-fixed kernel with the selected AMDGPU generation;
vendor user-space compatibility tables do not prove that a DKMS module builds
and runs on every later kernel. Deterministic monitoring may report relevant
critical-advisory or vendor-support drift, but it must not update an accepted
kernel, driver, or trust decision automatically.

Do not assume that a paid cloud VM remains available across tasks or testing
rounds. Prefer completing a coherent batch of locally testable or common
refactors before the next provider integration test so that one paid run
exercises the updated code together. Test earlier when a provider-specific
assumption must be measured before implementation can proceed safely or when
later work would otherwise depend materially on an unverified assumption.
Treat each DevCloud VM as an ephemeral, explicitly coordinated acceptance
round and consolidate its remaining ROCm-only questions rather than assuming
an earlier instance still exists.

### Experimental AMD DevCloud path

AMD DevCloud is not currently part of the Hot Aisle and Azure guarantee. Its
legitimate role is a narrow experimental MI300X environment for packaged AMD
hipCIM, CuPy, and, only when genuinely needed, packaged hipDF components.

Controllable bare-OS provisioning may make DevCloud a stronger reproducibility
target. Promotion to first-class support requires demonstrated reproducibility
of setup, permissions, ROCm reconstruction, the packaged environment,
validation, recovery, and documentation, followed by explicit maintainer
approval. Keep it experimental until then; architectural appeal alone is not
evidence of readiness.

Preserve these boundaries:

- AMD DevCloud instance provisioning remains manual.
- Keep the Ubuntu `doctl` control-client path canonical until another client
  path is actually exercised. A supplementary AMD DevCloud Windows path may
  use native PowerShell, Windows OpenSSH, and PowerShell-native JSON handling;
  do not require WSL merely to control a Linux Droplet. Treat that path as
  DevCloud-specific and do not imply analogous Azure or Hot Aisle behavior
  without separate evidence.
- Use narrowly scoped named API contexts. An ordinary provisioning token may
  remain available when the user deliberately stores and protects it for
  reuse; recommend provider-side revocation and local context removal for
  intentionally temporary tokens. Keep the more privileged destructive
  rebuild token separate and short-lived. Never put either token in repository
  files, commands, retained logs, or environment receipts.
- Automate only the demonstrated root-to-user handoff and in-VM bare-OS ROCm
  and packaged environment.
- Require the root bootstrap to run as root and receive the target username and
  authorized-key material explicitly. It may create or recognize one
  password-disabled ordinary user, establish only the required groups and
  reviewed sudo policy, and validate the resulting static state. Preserve valid
  custom or unknown account state rather than becoming a general account
  reconciliation engine.
- Install the project-owned authorized-key state with the intended user and
  group ownership, mode `0700` for `.ssh`, and mode `0600` for
  `authorized_keys`. Do not modify `sshd_config`, disable root SSH, or broaden
  the task into general SSH-server management.
- The adopted password-disabled ordinary-user contract is full `NOPASSWD`
  sudo. Do not change that contract without an explicit maintainer decision.
  Install only a project-owned sudoers fragment, write it atomically with root
  ownership and mode `0440`, and validate the complete sudoers policy with
  `visudo --check`.
- Require a separate SSH login test before ending the root session. Static
  server-side checks do not prove that the intended client authentication and
  network path work.
- A root-owned clone under `/root` may remain as an audit and recovery artifact
  when it contains no retained credentials and is checked out at a reviewed
  immutable commit or tag. Do not replace it with piping a mutable network
  response into a root shell.
- Begin ordinary-user setup with a small read-only handoff preflight. Verify
  the current non-root identity, home, repository access, effective required
  groups, and the explicitly adopted sudo contract without claiming ROCm or
  GPU readiness before those components are installed.
- Before the first ordinary-user setup mutation, revalidate the expected OS and
  conservatively inspect AMDGPU- and ROCm-related package and APT-repository
  state with a finite provider-owned sentinel list. The initial bare state must
  have the expected AMD PCI device `1002:74b5`, no loaded `amdgpu` module or
  `/dev/kfd`, and none of the explicitly enumerated project-recipe package,
  repository, command, or versioned-path artifacts. Generic `/dev/dri` may be
  present for the Virtio display, and generic `dkms` presence does not establish
  AMD-stack ownership. Accept later project-managed state only when exact stage
  markers and exact stage-owned artifacts agree. Treat failed observations,
  partial project artifacts, and contradictory stage state as unknown; preserve
  and refuse it rather than attempting cleanup or migration.
- Bound that strict admission classifier to the provider-specific bootstrap
  through ROCm userland, including the system-upgrade, tmux, reboot,
  repository-bootstrap, and driver milestones it already tracks. Later common
  system-package and Python-environment stages use ordinary milestone
  resumability and downstream validation; do not add their markers or artifacts
  to the DevCloud admission classifier merely because the DevCloud setup invokes
  them.
- Keep DevCloud admission deliberately conservative but non-exhaustive. Do not
  search open-ended package-name prefixes, repository contents, installation
  paths, or other text in an attempt to recognize every historical ROCm state.
  The finite checks detect known relevant conflicts without becoming a general
  compatibility or package-reconciliation framework.
- Treat the currently observed DevCloud target as one Ubuntu 24.04 bare-OS
  MI300X Virtual Function with native architecture `gfx942`. Confirm that
  identity after driver installation rather than assuming that the provider
  image has remained unchanged.
- Do not currently format, mount, or otherwise automate the provider-advertised
  5 TB NVMe scratch disk. The approximately 700 GB boot filesystem is not known
  to be insufficient for the repository's bounded ComfyUI and manual Ollama
  paths. Ollama can select another model directory with `OLLAMA_MODELS`, but
  that configurability does not make scratch storage persistent. Reconsider a
  strictly opt-in scratch workflow only after a concrete accepted workload
  needs it and the live device identity, empty-state recognition, mount policy,
  and loss behavior across reboot, rebuild, and deletion are established.
- Initialize the shared conservative UFW TCP/22 baseline immediately after the
  ordinary-user preflight and before the general system upgrade when the live
  image is recognized as FRESH. Keep classification outside milestone-wrapped
  work so every non-plan rerun also preserves and reports CUSTOM or UNKNOWN
  state. In plan-only mode, describe the check and potential action without
  collecting sudo-backed UFW state. Continue without firewall changes for
  CUSTOM state; stop without firewall changes for UNKNOWN state.
- Separate the existing-package upgrade and AMDGPU DKMS installation with a
  reboot, then require another reboot after DKMS installation. A reboot stage
  is complete only after a later invocation observes a different Linux boot
  ID; successful return from a reboot command or an SSH disconnect is not
  proof that a new kernel instance started.
- For the accepted DevCloud Noble GA generation, inspect the installed package
  for the running kernel before the existing-package upgrade. Retain plain
  `apt-get upgrade` when it already meets the advisory-specific fixed floor;
  permit new dependency packages only when it is below that floor. Reject
  another kernel stream, malformed package state, an invalid comparison, or a
  post-reboot kernel still below the floor. A required transition may select a
  later GA ABI when Ubuntu no longer publishes the exact floor, but that does
  not pre-approve its AMDGPU or workload compatibility and does not change Hot
  Aisle or Azure update policy.
- Keep the complete common minimum baseline as the default DevCloud setup.
  A future explicitly experimental `--experimental-minimal-rocm` mode may stop
  only after the repository bootstrap, exact AMDGPU DKMS and APT-resolved
  firmware, versioned AMD SMI and its required ROCm core, driver reboot, and
  complete post-driver verification have succeeded. Its claim is limited to
  driver, device, and AMD SMI readiness for separately supplied compatible
  software; it is not a HIP workload-validation result, an Ollama validation
  result, or a substitute for the default baseline. Do not add a ROCm
  userland-only mode: every repository-managed ROCm userland path requires its
  corresponding validated driver foundation.
- Do not call the Azure-oriented
  `ensure_groups_maybe_require_relogin_dont_wrap` from the DevCloud root
  bootstrap. It discovers a user through `logname` and owns an Azure login
  refresh boundary, while DevCloud has an explicit target user and a separate
  SSH handoff. If demonstrated duplication later justifies a shared primitive,
  make it accept an explicit username and keep group mutation separate from
  provider-specific login or handoff policy.
- Use an ordinary Python virtual environment with pip for the demonstrated
  packaged recipe. Do not introduce Conda without a concrete compatibility
  requirement.
- Use packaged `amd-cupy` and `amd-hipcim`; do not source-build ordinary CuPy
  merely for symmetry.
- Preserve the pinned Noble repository-bootstrap package
  `amdgpu-install_7.2.3.70203-1_all.deb` for the ROCm 7.2.3 signing key,
  userland sources, and package generation. Override only its `amdgpu.list`
  conffile with the exact reviewed AMD GPU Driver 31.60 Noble source; do not
  install the 31.60 repository-bootstrap package because it also selects newer
  ROCm and graphics feeds. Install the exact direct `amdgpu-dkms` requirement
  from that driver source and let APT resolve its declared firmware and build
  dependencies. Verify the resolved firmware package and version as part of
  the selected generation instead of manually reproducing the dependency
  graph. Install the complete versioned `rocm7.2.3` metapackage, never the
  unversioned `rocm` metapackage, so later manual side-by-side experiments do
  not inherit avoidable package stomping. Refuse source drift, conflicting
  single-version or mixed ROCm package state, and unreviewed driver or firmware
  generations instead of attempting an automatic migration or cleanup.
- Treat ROCm 7.2.3 system packages with the exact ROCm 7.2.0 AMD Python package
  index, `https://pypi.amd.com/rocm-7.2.0/simple/`, as one deliberately
  observed packaged recipe. Do not generalize that cross-patch result into
  arbitrary ROCm and Python package compatibility.
- When packaged hipDF is adopted later, keep its ROCm 7.2.3 AMD Python index
  and direct requirements in a separate provider-owned requirements input.
  Install that more patch-sensitive group into the shared environment before
  resolving the ROCm 7.2.0 hipCIM/CuPy group. This ordering reproduces the
  observed recipe; it does not lock transitive dependencies or establish
  package provenance.
  Let both operations honor wheel metadata, then require a final `pip check`
  and complete post-install workload validation. If the later operation makes
  hipDF invalid, fail and revisit only demonstrated constraints rather than
  bypassing dependency metadata.
- Add an idempotent project-owned `.profile` block selecting
  `/opt/rocm-7.2.3/bin`; do not make setup or validation depend on the mutable
  `/opt/rocm` alternative. Keep `LD_LIBRARY_PATH` explicit and scoped to the
  relevant command, shell, or virtual environment. Print and document the
  versioned library paths rather than editing `ld.so.conf`, running persistent
  dynamic-linker-cache configuration, or globally exporting the variable.
- Probe and report the actual environment and package versions. Retain output
  as acceptance evidence when the acceptance workflow calls for it; do not
  infer a persistent artifact from this requirement alone.
- Fail clearly when the known assumptions stop holding.
- Make the adopted minimum DevCloud environment pass the common default main
  validator, but do not require optional feature parity with Hot Aisle or
  Azure.
- Do not support arbitrary ROCm and Python package matrices.
- Do not source-build or forward-port hipDF.
- Do not create or maintain a downstream GPU-library patch collection for this
  path.

A possible presentation or other external use case does not establish a
deadline or imply continuous maintainer availability. Ask for current
scheduling context before turning that possibility into deadline-driven work.

## Closed decisions that must not be reopened implicitly

### RPP legacy Canny exclusion

The previously considered RPP host-versus-device Canny demonstration is closed
for the current bootstrap baseline. AMD-distributed RPP 2.2.1 for ROCm 7.2.3
does not export the legacy `rppi_canny_edge_detector_*` APIs, and the older
legacy implementation inspected in RPP 1.9.10 for ROCm 6.4.4 is not a suitable
correctness reference. Source retained behind legacy-support paths does not
change the shipped-package contract.

Do not add an RPP legacy-Canny install or validation path, compatibility
workaround, ROCm 6.4.4 downgrade, or custom RPP rebuild requirement. This is a
narrow finding about the legacy Canny path, not a claim that RPP or ROCm
computer-vision functionality is generally unavailable or broken. RPP may be
considered for some other bounded use only after a separate concrete bootstrap
requirement is reviewed; this decision does not change the validated ROCm 7.2.3
MI300X baseline.

### RX 7600 XT retirement and local `gfx1101` staging

The RX 7600 XT `gfx1102` card remains retired inventory awaiting sale or
handoff. Its former Ryzen 7 7700X host has instead been retained temporarily as
a local Radeon PRO W7700 `gfx1101` integration and staging testbed.

- Do not recommend additional local `gfx1102` testing as a prerequisite for
  retirement or sale.
- The W7700 testbed may answer architecture-level questions inexpensively, but
  do not treat it as proof of Azure V710 SR-IOV, firmware, hypervisor, provider
  image, or cloud-driver behavior. Azure remains authoritative for those
  provider-specific claims.
- Do not make supported setup or validation depend on retaining the local
  testbed. It is expected to be a temporary role, not a new supported provider
  or permanent hardware requirement.
- Do not repeat the already completed cloud-substitution drill.
- Card sale logistics and later personal workstation upgrades are not
  repository tasks.

### Hot Aisle substitution and profiling

The Hot Aisle MI300X substitution and hardware-counter profiling question has
been answered sufficiently. Do not repeat it merely to reconfirm retirement.

Observed `rocprof-compute` behavior from ROCm 7.2.4 and profiler 3.4.0 was
version-specific. In particular, isolated Python dependencies, a pandas 2.3.3
workaround, ROCPD use, application replay behavior, and analyzer warnings must
not become permanent bootstrap assumptions.

`rocprof-compute` automation is deferred, not permanently prohibited. If a
future project genuinely requires repeatable MI-series profiling, a small
version-aware helper may be worthwhile after probing the then-current tools.
It must not delay the current bootstrap, documentation, or experimental
DevCloud work.

The longer-term H200 versus MI300X execution-motif study belongs in a separate
project. Do not turn it into this repository's backlog unless the maintainer
explicitly changes scope.

## Baseline versus experimental behavior

Baseline validation must use the native detected architecture and ordinary
provider-supported environment. Experimental knobs and performance results
must be opt-in and labeled non-baseline.

Setup capability gates and main-validator gates must remain symmetric. Every
capability gate or deliberately bundled set of gates enabled by a provider
setup script must correspond to the same complete capability gate or bundle in
the common main validator. A setup option may use different action-oriented
wording from its validation strict-presence option, but they must describe the
same environment and required checks. Once an optional environment is present,
the validator may activate its complete gate automatically; a strict-presence
option must additionally fail when that environment is absent.

Choose the baseline and optional gates deliberately. Balance what a broad set
of users needs in a useful minimal environment against the maximal supported
setup, prerequisite relationships between gates, installation and validation
time, and maintenance cost. Do not place a dependency in the baseline solely
because an optional gate needs it. Setup-mechanics controls, validation-policy
controls, non-workload convenience utilities such as fastfetch, and explicitly
separate manual experiments do not become capability gates merely because they
have command-line options.

Provider setup scripts should complete all applicable APT and other system
package work before beginning pip-backed environment stages. This deliberate
phase ordering may split an optional gate so that its system prerequisites run
before an otherwise unrelated baseline Python environment. It does not relax
the setup-to-validation gate correspondence. Keep a system dependency in that
early phase only when its gate is requested, unless it is independently part
of the baseline or moving it would create a demonstrated dependency or safety
problem.

Never enable `HSA_OVERRIDE_GFX_VERSION` by default. It changes the architecture
reported to the runtime but does not create missing code objects. An override
can cause segmentation faults, invalid-device-function failures, or other
runtime errors when binaries were not compiled for the reported target.

The optional Azure CuPy `gfx1101` plus `gfx1100` build is an intentional narrow
compatibility and performance mechanism. Do not generalize it to `gfx1102`,
`gfx1103`, `gfx1104`, other RDNA targets, or unrelated architecture families
without a validated repository use case. Any such expansion remains subject to
the scope freeze.

Do not silently let an externally set HSA override contaminate a baseline
result. Follow the README's documented validation boundary and keep any manual
override-assisted smoke explicitly experimental.

Treat `ROCBLAS_USE_HIPBLASLT` as a version- and architecture-sensitive
performance option, not a correctness requirement or universal speedup.

Do not make this repository a general unofficial platform-enablement layer.
Apply the following distinction:

1. For an official or explicitly supported upstream platform, normal repository
   support may be considered within project scope and maintenance budget.
2. For an explicitly experimental upstream platform, repository support may be
   considered deliberately, but upstream experimentation does not automatically
   create a repository support obligation.
3. For an unsupported platform, a narrow experiment may be used for a concrete
   diagnostic, upstream bug reproduction, or explicitly approved compatibility
   investigation. It must not create a baseline support promise, continuing
   maintenance obligation, or precedent for other unsupported matrix cells.

Source-level portability, successful CuPy JIT execution, and isolated passing
examples or smoke tests are evidence about the tested combination, not proof of
upstream platform support. Do not add general repository workarounds merely to
make unsupported libraries run on unsupported GPU families or providers.

The existing hipCollections `gfx1101` validation patch and optional CuPy
`gfx1100` fallback with manual `HSA_OVERRIDE_GFX_VERSION` use are grandfathered
narrow diagnostic or compatibility exceptions. Preserve their explicit scope;
do not remove them under this policy or treat them as precedents. Azure V710
support does not currently include hipCIM, hipDF, or general RAPIDS-on-RDNA
support. Emerging upstream RDNA work may justify a future deliberate review,
but does not itself expand this repository's support contract.

## Canny and CuPy validation

The custom CuPy Canny workload critically depends on custom and JIT-compiled
CuPy primitives. Templates, `atomicCAS`, and both 32-bit and 64-bit integer
paths are required compatibility coverage, not optional feature exploration.

The implemented smoke uses one primitive-level `ElementwiseKernel`, not a
miniature union-connect or connected-components algorithm. It runs both a tiny
deterministic semantic case and a million-attempt scale case for `int32`,
`int64`, and high-range `uint64` values. Preserve its independent NumPy
references for final values and `atomicCAS` returned-old-value counts. Do not
expand it into CCL, root chasing, hysteresis, or performance benchmarking.

The current bundled NumPy/CuPy main smoke test also compares boolean-mask
indexing and paired multi-axis integer advanced-index gathering against NumPy.
Those operations allocate their results normally. Preserve that useful fancy-
indexing coverage, but do not describe it as direct validation of `take`, take-
style gathering with preallocated output, scatter behavior, or identical API
edge cases and internal kernels. The current bundled smoke contains no explicit
NumPy or CuPy `take` call and no preallocated gather output.

The separate Canny operator is already transitioning to explicit NumPy/CuPy
take-style gathering with preallocated output to control intermediate
allocations. Do not infer coverage of that contract from the current bundled
smoke's fancy indexing or from whichever internal operations an upstream
library happens to use. Wait for a stable application checkpoint before adding
a direct `take(..., out=...)` comparison, unless a demonstrated provider
compatibility question makes that operation an explicit bootstrap contract
sooner. If added, test the public NumPy and CuPy APIs directly and retain fancy-
indexing coverage as a distinct case rather than substituting one for the
other.

On ROCm 7.2 HIPRTC, the smoke deliberately uses the version-sensitive
`__hip_internal` type traits without a fallback that could hide interface
drift. Its CUDA NVRTC branch uses `cuda::std` traits as an inexpensive local
development check. A CUDA pass does not substitute for ROCm acceptance.

A failure may identify a CuPy, ROCm, compiler, or runtime defect affecting
other users. Do not automatically dismiss it as an application-only problem.
The packaged hipCIM correctness smoke and the custom CuPy primitive smoke answer
different questions; one must not be used as a substitute for the other.

Do not copy the full Canny application into this repository. Application work
belongs in its own project.

The packaged DevCloud hipCIM smoke is a deliberate narrow exception to purely
generic library coverage because Canny is the only adopted hipCIM API. Compare
`cucim.skimage.feature.canny` directly with `skimage.feature.canny` after each
library's `img_as_float32` and `rgb2gray` conversion, using `sigma=1.5`, low
threshold `15/255`, high threshold `35/255`, and `mode="nearest"`. Use a small
deterministic repository-owned fixture, report the percentage of disagreeing
pixels, and set any acceptance tolerance only after recording a representative
measurement. Apply no dilation or other edge post-processing before comparison.
Do not copy the application image or its custom Canny pipeline, and do not turn
this correctness check into a benchmark. Keep the comparison script independent
of ROCm-specific package names and runtime setup so it can also run with cuCIM
on CUDA during local development. An explicit debug option may write the
repository-owned fixture, both final edge maps, and a disagreement image; the
ordinary validation path must remain artifact-free. CUDA-side agreement may
guide fixture development but does not substitute for DevCloud acceptance.
This is representative end-to-end coverage of the upstream cuCIM Canny API,
not the custom CuPy Canny application and not proof of a particular internal
gather implementation or allocation strategy.

CuPy installation is environment-dependent. The supported Hot Aisle and Azure
paths intentionally build pinned upstream CuPy from source and preserve their
existing architecture handling. The experimental AMD DevCloud packaged
environment instead uses packaged `amd-cupy`. Do not force either installation
model onto the other environments merely for structural consistency.

Setup and validation CLI terminology must distinguish the source-built CuPy
environment from the packaged AMD DevCloud RAPIDS environment. The
source-built environment is shared by multiple workloads, so its validation
gate includes both the CuPy custom-kernel smoke and the Numba smoke. Canny
depends on CuPy and Numba-relevant behavior. The explicit oneTBB selection,
however, is retained for the private MLP workload's Numba `parallel=True` and
`prange` CPU activation functions, not because Canny requires TBB and not
because Numba or oneTBB are CuPy dependencies.

The MLP backend comparison measured its ReLU-heavy network at approximately
14.5 minutes with default TBB versus approximately 19 minutes with OpenMP.
Reducing the thread count provided relatively little ReLU benefit, while
sigmoid-heavy networks slowed substantially with fewer threads, so the
all-thread default and TBB were intentionally retained. Do not claim a TBB
advantage over workqueue; that comparison was not performed.

A future optional MLP-specific environment may provide an
Intel-oneMKL-backed NumPy alongside source-built CuPy on separately accepted
Hot Aisle and AMD DevCloud MI300X generations whose live CPU probe identifies
the expected Intel Xeon host. Hot Aisle currently publishes Intel Xeon options
for its MI300X systems, but that is a dated provider observation rather than a
permanent VM promise. Keep the environment separate from both the common
baseline and packaged AMD RAPIDS environment, preserve explicit provider
orchestration, constrain the Intel package source and selected CuPy tag or
commit exactly, and validate functional NumPy and CuPy execution without
importing the private benchmark. Building CuPy from source gives the project
control over the selected upstream release instead of depending on the
`amd-cupy` publication cadence; it does not authorize a moving-latest install.
A repository-owned compatible wheel cache may avoid repeating the same
expensive build, but its key and acceptance checks must cover the source
revision and relevant Python, ROCm, architecture, build, and platform
generation. Do not turn that cache into a general wheelhouse or
cross-generation compatibility promise.

For the source-build paths, retain the underlying CuPy build exit status, keep
a full explicit log, provide useful bounded failure context, and avoid hiding
all progress from the terminal.

## hipCollections and hipDF boundaries

The current hipCollections validation smoke uses the
`STATIC_MAP_HOST_BULK_EXAMPLE`. Keep that smoke separate from the documented
aggregation methodology; do not redesign it merely to mirror the workload
methodology.

Keep the full applied GMV aggregation workload distinct from its isolated GPU
execution motif. The full workload filters completed order items, derives
`order_date` from `created_at`, groups by `(order_date, category)`, and computes
`SUM(quantity * unit_price)`, `SUM(quantity)`, and `COUNT(*)`. It requires
hipDF and may be promised only through the experimental AMD DevCloud path after
packaged hipDF is deliberately adopted and validated; it is not part of the
Hot Aisle, Azure, or common baseline guarantee. Its current low-arithmetic-
intensity, irregular-memory-access motif is hash-based GROUP BY group discovery
and probing with composite keys, represented by cuco/hipCollections
`static_set`-style insertion and probing. Integer-encoded composite keys may be
prepared outside the isolated primitive's timed region.

This direction follows the observed cuDF 25.10 design, on which the relevant
hipDF 26.03 implementation is based: representative row indices or unique key
rows are discovered through a `static_set`, while aggregation results use
separate sparse column storage. Treat that observation as the rationale for
the study's current motif, not as a general compatibility or implementation
guarantee for future cuDF or hipDF releases.

The earlier `static_map` direct-aggregation and host-bulk `insert_or_apply`
framing remains historically valid as a separate experiment. Do not describe
it as the current representative motif, retrofit existing benchmark or
validation results as `static_set` measurements, or replace a working
`static_map` workload or smoke merely to match the new study direction. Add a
new `static_set` workload to this bootstrap only if a separately reviewed
environment-validation contract actually requires it; the external execution-
motif study alone does not establish that requirement.

Preserve immutable hipCollections and ROCmDS-CMake dependency pins and the
purpose of narrow compatibility patches. Do not remove an ugly workaround only
because cleaner-looking code seems possible. First identify the validated
compatibility reason and test the replacement on the relevant targets.

Packaged hipDF on an explicitly aligned experimental environment is distinct
from hipDF source builds. Source-building, forward-porting, and maintaining
rocThrust, rocPRIM, libhipcxx, or hipDF compatibility patches remain outside
the supported baseline and normal maintenance budget.

## UFW safety contract

Hot Aisle and Azure both invoke the shared conservative UFW initializer. Azure
network security controls are defense in depth, not a replacement for the
guest firewall. Future providers may skip or relax guest-firewall validation
when UFW is unavailable or not user-controlled.

The UFW state model is intentionally narrow:

- `FRESH`: UFW is installed, exactly inactive, has no UFW-added user rules,
  and has the expected package-default policies. Only this state may be
  modified automatically.
- `BASELINE`: UFW is exactly active, has default-deny incoming and
  default-allow outgoing policies, and has exactly the project-created TCP/22
  rule set. This state is a no-op.
- `CUSTOM`: UFW output is interpretable but differs from FRESH and the exact
  project baseline. Preserve it and report diagnostics.
- `UNKNOWN`: required output cannot be interpreted confidently. Preserve it,
  report diagnostics, and refuse automatic firewall changes.

The governing principle is:

```text
recognize EMPTY state
recognize OUR exact baseline
otherwise hands off
```

The complete known `ufw status` output is deliberately part of the exact FRESH
and BASELINE fingerprints, alongside `ufw show added` and the selected
`/etc/default/ufw` values. Do not replace that recognition with first-line-only
status parsing unless the maintainer explicitly reopens this decision. An
output or formatting change conservatively producing a non-baseline
classification is an acceptable false negative; recognizing changed behavior
as the known baseline is not.

Do not build a general UFW reconciliation engine. Do not reset UFW, delete or
reorder existing rules, broaden restricted SSH access, loosen default-deny
outgoing configurations, or repair active custom configurations.

Use exact C-locale interfaces for classification. Do not use fuzzy checks such
as `grep active`, because `inactive` contains `active`. Prefer exact status
lines, `ufw show added`, and exact values from `/etc/default/ufw`. Parsing
failure must reduce confidence and must never increase willingness to modify.

Before initializing FRESH state over SSH, use the current SSH session to verify
that the server-side port is TCP/22. Do not discover an arbitrary SSH port and
adopt it as a new project baseline. Apply changes in this order:

1. allow TCP/22;
2. set default allow outgoing;
3. set default deny incoming;
4. enable UFW.

If UFW is missing, refresh APT metadata only on that missing-package path before
installing it. Do not force an extra metadata refresh when UFW is already
installed, and do not add cache-age tracking without a demonstrated need.

UFW validation shares the setup classifier and remains observational:

- default strict mode: only BASELINE passes;
- `--relax-ufw-checks`: classify and report every state without gating the
  overall validation run;
- `--skip-ufw-checks`: perform and report no UFW validation;
- skip and relax are mutually exclusive.

Do not restore the old fuzzy active-state check or automatic repair guidance.
Do not add independent semantic parsing for active state, policies, or TCP/22
beyond the inputs required by the shared classifier.

## Bash and repository structure conventions

Preserve existing code style unless it interferes with correctness, safety, or
the explicit task. Do not opportunistically normalize surrounding Bash.

Prefer semantic simplicity and human-auditable control flow over syntactic
compactness or superficially more robust machinery. Do not refactor merely to
reduce line or branch counts, and do not replace explicit logic with abstraction
or indirection when that makes behavior harder to inspect. A large explicit
state detector may be the clearest representation of an inherently detailed
state machine. For genuinely necessary complexity, use brief plain-language
comments to explain why it exists; avoid comments that only restate the code.

Audit style differences only when they may reveal inconsistent engineering
policy. Choices such as `grep` versus Bash matching, here-documents versus other
text construction, `case` versus `if`/`elif`, or test-global mutation versus
explicit data flow warrant reconciliation only when they materially affect
readability, auditability, testability, failure behavior, portability,
maintainability, or control-flow clarity. Preserve equally valid local styles
when their context explains the difference.

- Constants belong near the top of the appropriate file.
- Group semantically related variables together and use one visibility boundary
  for the group. Cross-file public constants belong together in the relevant
  variable file; function-private constants and working state remain private
  to their implementation. Do not split one feature's public constants between
  its variable and function files.
- Provider-specific configuration constants that are used across scripts or
  expected to change with a provider image, platform generation, or supported
  recipe belong in `setup/<provider>/lib/<provider>_vars.sh`, unless an
  inspectable provider-owned manifest deliberately owns the value as part of
  one resolver or package-manager input. Keep script-local CLI tokens and
  private implementation literals in the script that owns them.
  Tests may keep self-contained fixture values, but should source the provider
  variables instead of duplicating a production value when exact agreement is
  part of the test contract.
- Share a configuration value only when its identity is part of the common
  contract. Equal observations that may drift independently remain
  provider-owned; do not deduplicate them merely because their current text or
  version happens to match.
- Reuse an existing variable when it already represents the required value in
  the current scope and doing so keeps ownership and data flow clear. Do not
  force reuse when values only happen to match, may drift independently, or
  would introduce misleading coupling or implicit mutable state.
- Source-only variable files may use a file-scoped ShellCheck `SC2034`
  suppression because standalone analysis cannot see their consumers. Explain
  that suppression in the file, do not export values solely to silence the
  warning, and also ShellCheck the consuming scripts with source following
  enabled so their use of the variables is analyzed.
- Private constants tightly coupled to common classifier functions may remain beside
  those functions; do not create `comm_shared_vars.sh` merely for structural
  symmetry.
- Name setup stages, reboot identifiers, helpers, tests, and backlog items for
  the action or state they own. Avoid numbered phase names that require a
  separate mapping to explain their purpose. Numbered planning labels may
  organize transient discussion, but do not become persistent implementation
  identifiers or structure by default.
- Give nontrivial executable scripts a `--show-plan-only` mode when they can
  provide a truthful, useful preview. A plan-mode parent must propagate that
  boundary to nontrivial child scripts. Plan mode must not mutate state or
  require privileged or environment-specific live probes; it may inspect
  project-owned local markers when that improves the preview. It should say
  which checks and actions were intentionally not performed. Do not add a
  meaningless plan flag to a simple read-only validator that is not part of a
  plan-mode workflow.
- Functions used across file boundaries must not use a leading underscore.
- Private helpers and private working variables may use leading underscores.
- Prefer braced variable references, especially for private variables.
- For shell functions generally, including functions in sourced libraries,
  preserve the lightweight minimum: document arguments using the
  surrounding `# Usage:` style and add concise `# Returns:` documentation when
  return status is meaningful. Add input, output, external-state, or side-effect
  details when they are not clear from the short local context, but do not
  mechanically expand obvious library helpers into repetitive comment blocks.
- In every user-facing executable shell script, give each function a compact
  interface comment and keep it synchronized with behavior. Use the
  surrounding `# Usage:` style with purpose-revealing parameter names, then
  summarize `# Inputs:`, including positional arguments, stdin, and relevant
  environment or external state; `# Outputs:`, including stdout, stderr,
  files, and other side effects; and `# Returns:`, including meaningful status
  values or process-exit behavior. Explicitly distinguish data printed to
  stdout from a shell return status. Avoid boilerplate that merely restates an
  obvious body. Apply the same convention to test helpers when their contract
  is not apparent from short local use; one-line cleanup functions and simple
  command doubles do not need ceremonial comments.
- Existing setup entry scripts intentionally use a marked main section instead
  of a `main` function. Do not begin new setup actions before that marker.
- Idempotent checks that must run on every invocation should normally remain
  outside milestone-wrapped stages.
- Treat setup milestone paths as repository state, not generic filesystem
  inputs. A completed or pending marker must be absent or a non-symlink regular
  file; refuse symlinks and other file types rather than following them or
  treating them as completed work.
- Setup entry points currently assume one coordinated invocation per checkout
  and host. Do not add per-stage `flock` calls or imply concurrent mutation is
  supported without first defining a useful machine-versus-checkout lock scope,
  plan-only behavior, and recovery contract. If demonstrated concurrent use
  justifies locking later, prefer one entrypoint-level lock over scattered
  stage locks.
- Add a source guard only after the actual sourcing topology demonstrates that
  repeated sourcing can redeclare protected state or repeat harmful
  initialization. Do not add guards mechanically to utility, variable, or
  virtual-environment activation scripts.
- For a reboot that must be acknowledged across invocations, record the
  current `/proc/sys/kernel/random/boot_id` in phase-specific pending state
  before requesting the reboot. Do not create the completed marker until a
  later invocation observes a different valid boot ID. The same boot ID means
  the reboot is still pending and must not allow later stages to proceed.
- Supplementary-group changes do not by themselves require a system reboot.
  When setup needs the new groups in its current execution context, stop after
  mutation, require the user to end and recreate the login session, and verify
  effective membership on rerun. Do not use nested `newgrp` or `sg` processes,
  or attempt to terminate the parent SSH session, merely to avoid that explicit
  handoff.
- Non-stage setup helpers follow the existing `_dont_wrap` suffix convention.
- Keep locale changes scoped with a subshell when exact parsing requires
  `LC_ALL=C`, unless the repository later adopts an explicit global locale
  contract.
- Avoid implied cross-function global mutation when numbered arguments and
  printed return values remain simple.
- Avoid magic sentinel strings for unavailable observations.
- Do not prefer force or unconditional-overwrite options when a practical
  non-clobbering alternative exists. Reserve force options for narrowly known
  cases such as removing project-created temporary resources, or for cases
  where no practical safer alternative exists and the exact target is verified.
- Account for `set -euo pipefail`, pipeline status, command-substitution status,
  and commands that may legitimately return nonzero.
- Preserve the underlying command's exit status when adding logging pipelines.

Keep `set -euo pipefail` as a coarse fail-fast safety net, but do not rely on
`errexit` as the implementation of a helper function's error contract. Handle
failures explicitly when nonzero is expected or meaningful, partial system
mutation matters, cleanup or recovery is required, a useful diagnostic should
identify the failed operation, pipeline or command-substitution status is
nontrivial, or a helper must remain correct from a conditional context where
Bash changes `errexit` behavior. Do not mechanically wrap every straightforward
command in `|| return` or manual status handling when no special semantics are
needed.

Use Bash where the existing runner requires Bash. POSIX-compatible helper code
is welcome when it remains natural, but do not refactor working Bash merely to
claim POSIX compliance.

Do not split `setup/common/lib/util_funcs.sh` merely because it is large. It
currently groups stage and reboot orchestration, environment and safety checks,
UFW initialization, network and package setup, and Python-environment setup.
Add DevCloud-specific account, SSH, sudo, and handoff orchestration at the
DevCloud provider boundary. Extract a common helper only after a concrete
shared responsibility appears and the split improves conceptual ownership
without creating ravioli-style fragmentation.

Periodically inspect the whole repository structure, README, this agreement,
helper placement, test placement, and provider/common boundaries. Look for
misplaced details, duplicated or contradictory policy, stale rationale,
provider orchestration leaking into common helpers, or genuinely common
low-level primitives duplicated across providers. Identify concrete problems
and their consequences before proposing cleanup; do not use a coherence review
as standing authorization for broad refactoring.

## System safety and package handling

Provider-supported OS, driver, kernel, and APT state should remain conservative.

- Do not casually downgrade or mix system ROCm package generations.
- Do not globally replace ROCm libraries, TBB, or dynamic-linker configuration
  when a local environment or narrow wrapper is sufficient.
- Do not make Docker mandatory. The provider VM and its host ROCm stack are
  part of the validation target.
- Use timeouts selectively for network fetches, package operations, clones,
  downloads, or commands known to block. Do not put timeouts around everything.
- Treat optional repository failures separately from core Ubuntu, AMD, or
  provider failures.
- Never recommend broad artifact deletion for stage recovery. Identify the
  exact stage marker and artifacts owned by that stage.
- On a failed setup stage, stop and preserve the observed state and diagnostic
  evidence by default. Automatic rollback is appropriate only for trivial,
  fully project-owned, well-characterized, low-risk state. Package-manager,
  DKMS, driver, persistent-system, and otherwise ambiguous partial failures
  require explicit diagnosis and recovery rather than a guessed compensating
  transaction.

Ollama installation and model pulls remain manual because mutable registry
artifacts cannot currently be pinned reliably enough for the bootstrap
contract. Fastfetch remains optional and outside workload validation.

## ROCm paths and dynamic-loader state

Never modify system dynamic-loader configuration merely to expose a
project-specific ROCm stack. Do not edit `/etc/ld.so.conf`, add project ROCm
paths under `/etc/ld.so.conf.d/`, or run `ldconfig` for that purpose.

Do not persist `LD_LIBRARY_PATH`, `ROCM_HOME`, `ROCM_PATH`, `HIP_PATH`, or
similar runtime, build, or environment-selection variables in `.profile`,
`.bashrc`, `.zshrc`, other shell startup files, or equivalent system-wide
configuration. Persistent state can silently select different libraries,
code objects, compilers, or runtimes across shells and workloads. Keep such
values explicit and scoped to the relevant command, process, virtual
environment activation, or project-owned wrapper.

Keep environment selection strictly top down. Entry scripts may explicitly
assign and export values that govern their subsequent child processes, but
helpers should receive those selected values through arguments or printed
return values instead of implicitly consulting or mutating caller-global
environment state when explicit data flow is practical.

The narrow persistent exception is an exact versioned ROCm `bin` directory
added to `PATH` on a deliberately dedicated environment whose system stack is
pinned to that version. The DevCloud `/opt/rocm-7.2.3/bin` `.profile` block
follows this exception. CuPy upstream and AMD-fork operations have a separate
command-scoped contract: use conventional `ROCM_HOME=/opt/rocm` only after
canonicalizing the complete root reported by the `hipconfig` selected through
`PATH` and proving that `/opt/rocm` resolves to that same root. Keep the loader
path explicit and versioned. This validated CuPy exception does not authorize
generic reliance on the mutable alternative or persistent exports of library
and runtime-selection variables. `PATH` affects which executable is selected;
dynamic-loader and runtime-selection variables can change how that executable
behaves.

Apply this policy when reviewing existing scripts and documentation as well as
new work. Treat a concrete conflict as a bug or bounded migration task, but do
not launch a speculative environment-variable rewrite without identifying the
affected behavior and obtaining the normal review approval.

## Validation and evidence rules

Setup success is not equivalent to workload success. Validate important
packages by importing and exercising them with a small real workload.

Named target workloads explain why a capability matters; they do not imply
that a repository smoke mocks, reproduces, or exhaustively covers the full
application. State the narrow library, runtime, ABI, or execution contract each
smoke actually checks, and leave application-level regression coverage in the
application's own repository.

Prefer:

```text
probe -> run small real workload -> record result -> document limitation
```

over:

```text
assume -> abstract -> generalize -> discover drift later
```

Keep baseline validation fast, deterministic, and native. Optional or
experimental checks must be clearly separated and must not contaminate baseline
claims.

Cross-platform validation can provide an independent correctness and
portability check because different compiler, runtime, and hardware
implementations expose different hidden assumptions. Preserve narrowly useful
CUDA execution in a representative smoke when it improves development
confidence, but do not turn this repository into a CUDA validation project or
mistake a CUDA pass for ROCm acceptance. Exact private-workload regression
coverage belongs in the corresponding application repository.

Use both positive and negative tests when they exercise this repository's own
contract. Positive tests ask whether a supported capability works. Negative
tests should verify meaningful rejection, missing runtime or environment
detection, known-incompatible configuration handling, strict required-
environment absence, failure propagation, and conservative malformed or
unknown-state handling. Prefer representative tests whose value survives
forgetting the historical bug that motivated them; do not accumulate upstream
or application bug reenactments or build an exhaustive conformance suite.

Keep the main validator provider-neutral and capability-oriented across Hot
Aisle, Azure, and potentially AMD DevCloud. Provider or environment
fingerprints should mainly determine whether checks are applicable rather than
create separate provider-specific validation implementations. Add provider
specialization only when a concrete environmental difference requires it.

The current explicit shell tests and single `tests/run_local_tests.sh` driver
are the selected dependency-free organization at the repository's present
scale. Its explicit list provides one inspectable registration point, its
per-file headings localize failures, and each focused script owns its detailed
diagnostics. Multiple drivers would currently add duplicate registration or
ambiguous partial-suite selection, while Bats would add either a provider
bootstrap dependency or a vendored framework plus broad test conversion.
Keep `tests/README.md` as the human-facing semantic coverage map and usage
guide; do not duplicate the driver's executable registry or turn the guide into
a second backlog.
Intentionally remain with plain shell while those properties hold. Reconsider
Bats only when a concrete problem such as excessive runtime, nontrivial fixture
or setup/teardown machinery repeated across several tests, inadequate failure
localization, order-dependent global state that per-file process isolation no
longer contains, or a need for safe parallel execution makes the expected
benefit outweigh its provider dependency and migration costs.

Every test should protect a believable repository regression: a machine state,
input, command failure, or contract change that could make the assertion fail.
Do not retain assertions that only restate a literal fixture or prove that a
mock returns its configured value. A mocked low-level helper is appropriate in
a caller test when the real helper is covered separately where practical, or
when it is a thin system observation backed by provider acceptance evidence;
the caller test must still verify ordering, arguments, environment selection,
failure propagation, or another behavior not guaranteed by the mock itself.

Keep PATH-based command doubles local to one test process or command invocation,
place only the intended fake commands in the temporary directory, and make
unexpected argument shapes fail. Reset mutable scenario observations between
cases. When several variables describe one meaningful machine state, prefer a
named scenario helper if it materially shortens the causal explanation; do not
hide a simple scenario behind a generic fixture framework. Local orchestration
tests do not replace root-only checks, representative workloads, or provider
acceptance for behavior that depends on the actual kernel, package manager,
devices, driver, or ROCm runtime.

Do not standardize test implementation style mechanically. Use direct Bash
equality or `case` for one known scalar value, fixed-string line matching for
exact lines within files or multiline output, and regular expressions only
when the accepted language is intentionally a pattern. Mutable globals remain
reasonable for clearly named mock observations and scenario fixtures. Prefer
explicit arguments, return values, or scenario isolation when hidden mutation
creates order dependence, state leakage, or unclear failure behavior. Revise
existing tests only for a concrete correctness, auditability, portability, or
maintenance benefit rather than superficial consistency.

Treat each validation CLI gate as a meaningful environment or capability
bundle. If an optional environment is absent and not explicitly required,
skipping that entire gate is acceptable. If its strict-presence flag is used,
absence must fail. Once a gate is active, schedule every check defined as part
of it; do not report a broad gate as passing after silently skipping a required
check. Ordinary fail-fast behavior is still valid because a failed
required check fails the gate rather than partially passing it.

The packaged AMD DevCloud RAPIDS gate covers the shared workload environment:
selected CuPy and Numba capabilities motivated by the custom Canny workload,
the selected TBB backend coverage justified by the private MLP, and the
required packaged hipCIM Canny correctness check. This gate does not claim
complete custom-Canny coverage. hipCIM may remain in a separate Python script,
and packaged hipDF may be folded into the broader gate only if it is
deliberately adopted. Small orchestration duplication between this gate and
the source-built CuPy gate is preferable to introducing a fine-grained
capability framework.

Use evidence and reporting terms deliberately. A validation summary is the
human-readable PASS/FAIL/WARN-style result from validation orchestration. A
structured validation receipt is a possible future machine-readable or
persistent representation of validation results; it remains deferred until a
common summary and reporting design justifies it. Acceptance evidence means
retained logs, dated observations, README evidence, command output, or
measurements from real provider testing and does not imply a
repository-generated artifact. An environment report or snapshot probes and
presents the actual environment and does not itself imply persistence.

Words such as "record", "receipt", or "version-stamped" do not authorize
artifact generation. Specify a persistent artifact's ownership, format,
lifecycle, and purpose before implementing it. Setup scripts do not own or
write durable environment receipts, and setup success must not depend on
receipt creation. A narrow experimental path may provide a separate read-only
environment report after setup and validation. Retaining its output is an
acceptance workflow, not a setup stage or support guarantee.

Do not canonize observed cloud performance numbers as guarantees. Distinguish
cold-start, JIT, and cache effects from steady-state measurements when timing
is relevant.

## Editing and review workflow

Before editing:

1. inspect `git status`, the relevant committed code, and the README backlog;
2. determine what is already implemented;
3. state the smallest expected file and diff boundary;
4. identify any deviation from a previously reviewed prototype or behavior;
5. ask for approval first when the maintainer requested a plan or review gate.

When a proposed action, pause, refusal, or scope boundary materially follows
from this file or the README, identify the relevant section and briefly connect
it to the decision. This is especially important when a request appears to
conflict with an approval gate, safety boundary, closed decision, or canonical
backlog priority. Do not add citations mechanically to every routine action
when they would not improve clarity.

Local diff review does not replace whole-file and whole-structure review. For
meaningful changes, inspect the affected files in context and summarize changed
behavior, interfaces, defaults, environment variables, failure handling,
provider behavior, baseline-versus-optional or experimental behavior,
plan-only behavior, and testability when applicable. Also call out new
dependencies, support assumptions, and persistent or system-wide mutation.
State explicitly when a category does not change if its absence might otherwise
be ambiguous. These behavioral summaries are part of risk-based review rather
than cosmetic release notes.

During editing:

- Use the smallest coherent diff.
- Prefer plain language in public documentation, help text, diagnostics, test
  failures, and comments when it remains precise. Avoid specialized internal
  terminology when a direct description is clearer.
- Preserve unrelated user changes in a dirty worktree.
- Do not modify files outside the repository unless explicitly authorized.
- Do not create multiple backup, context, or TODO files inside the repository
  as an alternative to Git.
- Do not use stashes unless they materially simplify a real conflict, and do
  not create a pile of stashes.
- Commit a completed and reviewed unit as its own focused change when it has a
  coherent behavior and rollback boundary. Do not hold it merely to batch it
  with later unrelated work. Combine setup, validation, documentation, or
  provider-policy changes only when they describe or implement the same
  reviewed behavior; otherwise keep them in separate commits.

After editing:

- show or summarize the exact diff for maintainer review;
- run `git diff --check`;
- run syntax checks for changed shell and Python files;
- run `tests/run_shellcheck.sh`, which analyzes every repository shell file
  with source following enabled and source paths relative to each script;
- run `tests/run_local_tests.sh` when repository-local shell behavior is
  affected, and add new local or mocked shell tests to its explicit list;
- test important state matrices with mocks when live cloud access is unnecessary;
- use a supported cloud instance only when local or mocked checks can no longer
  answer the acceptance question;
- do not make expensive cloud testing the first iteration step;
- assume cloud VMs are destroyed after each explicitly coordinated acceptance
  round unless the maintainer says otherwise. Finish local work first, gather
  the remaining provider-only questions, and avoid planning incremental tests
  around continued access to an earlier paid instance;
- do not stage, commit, or push unless explicitly authorized.

The maintainer commonly reviews `git diff` in another terminal before allowing
staging. Respect that pause. When authorized to commit, stage only the reviewed
files and inspect the staged diff before committing. When authorized to push,
verify the intended commits and remote branch first.

Use concise commit titles and explanatory body paragraphs consistent with
recent repository history. For commits co-authored with Codex, preserve the
established closing clause:

```text
Co-authored by Yensong Ted Li and Codex
```

Never push merely because a commit was requested. Push only when the maintainer
explicitly authorizes it.

## Completion and handoff checklist

Before claiming a task complete:

1. verify the requested behavior, not just syntax;
2. confirm no unrelated files changed;
3. reconcile the README backlog with the completed work;
4. preserve any nested deferred task or durable non-goal before removing a
   completed TODO;
5. report tests that ran and important tests that still require a real provider;
6. distinguish committed, staged, unstaged, and pushed state precisely;
7. leave the next task governed by the README rather than inventing a parallel
   plan from historical context.

If a task would require new authority, a broader maintenance promise, or a
material change to the README's current ordering, stop and ask the maintainer
instead of inferring permission.
