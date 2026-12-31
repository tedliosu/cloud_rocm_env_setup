# Cloud ROCm Environment Setup

This repository bootstraps and smoke-validates practical ROCm cloud VMs for
ML and GPGPU development. Provider setup scripts keep cloud-specific
orchestration explicit, shared helpers own only genuinely common primitives,
and the main validator checks provider-neutral workload capabilities.

The design favors reproducible minimal environments, conservative system
mutation, small real workload checks, and maintenance costs that remain
realistic for a small project. Optional and experimental paths stay separate
from baseline guarantees.

# Reviews and Issue Reports

External review and in-scope issue reports are welcome. The project currently
accepts issues but not pull requests because the maintainer cannot commit to
reviewing arbitrary external diffs. Review invitations are read-only unless the
maintainer explicitly establishes a different boundary. See
[CONTRIBUTING.md](CONTRIBUTING.md) for the reporting policy, review lenses, and
a reusable handoff brief for human and AI-assisted reviewers. Report sensitive
vulnerabilities through the private route documented in
[SECURITY.md](SECURITY.md), not through a public issue.

# Repository Map

- `setup/amd_devcloud/`, `setup/azure/`, and `setup/hot_aisle/` contain the
  explicit provider setup paths. See the [Hot Aisle guest quick start](setup/hot_aisle/README.md)
  and the experimental DevCloud [manual `doctl` provisioning guide](setup/amd_devcloud/README.md)
  and [guest quick start](setup/amd_devcloud/guest_quick_start.md).
- `setup/common/` contains shared setup stages and requirements used by more
  than one provider.
- `lib/` contains small shared shell primitives.
- `validate/` contains the provider-neutral validator and representative
  workload smokes.
- `tests/` contains the local test driver, repository-wide ShellCheck entry
  point, and the human-facing [testing guide](tests/README.md).
- `security/` contains narrow deterministic security, provenance, and selected
  upstream support-contract drift checks. Scheduled automation reports drift
  without accepting new trust metadata or compatibility claims automatically;
  runtime and workload compatibility validation remains under `setup/` and
  `validate/`.
- `README.md`, `CONTRIBUTING.md`, and `SECURITY.md` describe support, public
  reporting, and confidential vulnerability reporting respectively.

# Purpose and Motivation

Installing packages, importing a library, or detecting a GPU does not by
itself establish that a ROCm environment is usable. Driver, runtime, compiler,
ABI, package, and provider-image interactions can still break real work. This
project therefore probes the live environment, runs small representative
workloads, and records what actually worked instead of treating installation
success as sufficient evidence.

The project is cloud-first because maintaining edge-case or unsupported local
ROCm hardware can consume substantial effort for limited practical value. CUDA
remains the maintainer's local environment for daily development, while
bounded ROCm cloud environments provide portability validation, comparative
understanding, and experience with another GPU ecosystem. Different
implementations can expose hidden assumptions and provide an independent
correctness and portability check, though agreement across them is not proof
of correctness.

Cloud images, kernels, drivers, ROCm releases, and package combinations change.
The repository therefore treats measured versions and validation results as
version-stamped evidence for particular environment generations, not permanent
promises about every image a provider has offered or will offer. It validates
the VM and host GPU stack intentionally: containers may help selected
workloads, but they do not remove the kernel, driver, device-access,
permissions, and runtime boundary on which ROCm execution depends.

The goal is to automate recurring setup and debugging pain without becoming
production infrastructure as code or a universal cloud abstraction. By
capturing experience from systems and cloud environments that many users may
not have the hardware access, budget, or time to investigate together, the
repository offers reusable, empirically validated guidance for similar use
cases while keeping its support and maintenance surface deliberately bounded.

# Guarantees

- Target cloud environments:
    - Hot Aisle MI300X, single-GPU VM instances
    - (optional) Azure `Standard_NV24ads_V710_v5` instances
        - Assumed base image: **NVV5 V710 ROCm Linux Image**, **Gen2** variant as of mid-2026; independently verified to be built on Ubuntu 24.04 ([product page on Microsoft Marketplace](https://marketplace.microsoft.com/en-us/product/amdinc1746636494855.nvv5_v710_linux_rocm_image))
    - (experimental) AMD DevCloud **Single GPU Plan MI300X Droplet**
      instances provisioned with the Ubuntu 24.04 Bare OS image
        - The root-to-user handoff and in-VM bootstrap through the common
          minimum baseline and packaged AMD RAPIDS gate are accepted for the
          tested environment generation. First-class provider support remains
          pending.
        - Provision the provider resource through the canonical
          [manual `doctl` guide](setup/amd_devcloud/README.md); keep that
          provider-side workflow separate from guest setup.
    - Exact kernel, ROCm, and `amdgpu` kernel module versions are intentionally reported by probe logic in scripts rather than hard-coded here.
    - Provider support applies to validated environment generations, not every image or software version a provider serves. Supporting a replacement generation does not imply continued support for the previous one. If provisioning cannot reliably select a supported generation, provider support may temporarily be marked transitional or suspended.
- Reproducible, *minimal* environment setup with Python dependencies constrained selectively when demonstrated compatibility, ABI, or reproducibility reasons justify it
- Safe, resumable bootstrap scripts with reboot handling
- Minimal validation to detect obviously broken environments (e.g., ROCm availability, basic workload execution)
- External inputs that the bootstrap owns use explicit source identities and
  verification appropriate to their privilege and reproducibility role.
  Mutable network content is not piped directly into a privileged shell, and
  selected unexpected origin, redirect, digest, or package-metadata changes
  fail closed for manual review.
  The Kitware bootstrap and Intel oneAPI signing-key downloads refuse
  redirects and check their reviewed artifact digests before installing
  their keyrings. After Kitware bootstrap, the `kitware-archive-keyring`
  package manages that keyring through APT.
  The optional Azure fastfetch stage verifies the pinned GitHub release
  package against a repository-recorded digest before installing it. The
  download permits one HTTPS redirect from the fixed release URL to
  `release-assets.githubusercontent.com`.
  The experimental DevCloud packaged RAPIDS stage downloads its two pinned
  AMD wheels without redirects and verifies their digests. Pip resolves the
  verified local wheels and remaining requirements together, with PyPI as
  the index declared by the recipe.
  Setup and validation check the reviewed commits for CuPy, ComfyUI, Triton,
  hipCollections, and ROCmDS-cmake before using their source. The direct Git
  clones refuse HTTP redirects, and setup checks CuPy's four submodule
  sources before fetching their parent-pinned commits.
  When the pinned CMake stage runs, it leaves an installed package that
  matches the exact APT version in place and refuses a different installed
  version or a partial package state before changing Kitware trust or APT
  configuration. A change to the pin is a reviewed environment-generation
  transition.
- New Python workload environments use Ubuntu's `python3-virtualenv` with
  seed downloads and periodic seed updates disabled. Setup fetches the
  exact reviewed pip wheel without redirects, verifies its digest, and
  installs it offline before pip resolves network requirements.
  Workload installs and wheel builds use one
  [security constraints file](setup/common/etc/python_security_constraints.txt)
  for both runtime and isolated build resolution. The pinned CuPy build
  requests `setuptools>=77` in its own isolated environment. It receives
  the same security floor even if the active environment already has a
  newer setuptools. See [pip's build constraints](https://pip.pypa.io/en/stable/user_guide/#build-constraints).
  The [narrow exception for Torch 2.11 on ROCm 7.2](AGENT_REFERENCE.md#package-requirements)
  lets pip install a setuptools wheel from PyPI first because the ROCm
  index alone could not meet the shared floor. Torch's
  [upper bound](setup/common/lib/shared_vars.sh) applies to that selection.
  Pip then resolves Torch and its dependencies against the ROCm index.
  A completed `ensure_base_dl_virtualenv` stage stays skipped. To inspect an
  existing environment as its owner, run
  `"$HOME/deep_learn_pyenv/bin/python" -I -m pip show torch setuptools` and
  compare the installed setuptools version with the reviewed range.
  A passing `pip check` alone cannot establish the security floor.
- Project-specific ROCm library and runtime selection remains process-scoped:
    - Setup does not add project ROCm paths to system dynamic-loader configuration or run `ldconfig` merely to make them globally visible.
    - Setup does not persist `LD_LIBRARY_PATH`, `ROCM_HOME`, `ROCM_PATH`, `HIP_PATH`, or similar runtime and build-selection variables in shell startup files.
    - A deliberately dedicated environment with a pinned system stack may add that stack's exact versioned `bin` directory to `PATH`. This narrow executable-selection exception does not permit persistent library or runtime-selection variables. The conventional `/opt/rocm` path is used for a CuPy-family command only after the repository proves that it resolves to the complete ROCm root selected through `PATH`; this does not authorize unverified reliance on a mutable alternative.
    - AMD DevCloud setup maintains that project-owned `/opt/rocm-7.2.3/bin` profile block immediately after the ROCm userland stage and prints a temporary current-shell `PATH` command, the pinned root, command-scoped `LD_LIBRARY_PATH=/opt/rocm-7.2.3/lib`, and CuPy-family `ROCM_HOME=/opt/rocm` guidance. DevCloud accepts that CuPy path only while the alternatives link resolves exactly to `/opt/rocm-7.2.3`. A rerun prints the guidance again while completed stages remain skipped; no separate path-report log is required. Setup does not change those runtime-selection variables in the invoking shell. After setup writes the profile block, end the existing SSH login and establish a new one before relying on or accepting the persistent `PATH`; the printed export is only the immediate-shell alternative.
    - The common main validator asks the `hipconfig` selected through `PATH` for its complete ROCm root, resolves and reports the canonical directory, and supplies that root plus its `lib` directory only within the validator process and its children. Activated upstream CuPy, `amd-cupy`, and hipCIM checks instead receive command-scoped `ROCM_HOME=/opt/rocm` only after it resolves to that same canonical root; their loader path remains the explicit versioned library directory.
    - The validator entry script owns that environment selection and passes selected paths explicitly into helpers that need them; helpers do not implicitly choose or modify the caller's ROCm environment.

# Non-Goals

- Genuinely production ready environment setup
- Bundling the complete application projects or workload implementations listed in [Target Workloads](#target-workloads), whether the workloads are public OR private; small repository-owned validation smokes remain in scope
- Redistribution of proprietary drivers, runtimes, binaries, and source code
- Academic and course provided program implementations that have not been explicitly approved for public release (please see [Private ONLY](#private-only) section under [Target Workloads](#target-workloads))
- General-purpose firewall reconciliation, source-IP allowlisting, dynamic DNS, or VPN infrastructure
- A universal supply-chain security framework, package manager, attestation
  service, or guarantee that canonical upstreams, release systems, runners, or
  published artifacts cannot be compromised. HTTPS and repository-recorded
  hashes provide bounded evidence, not absolute provenance.
- Managing user-wide Git configuration or enforcing provenance across entire
  upstream build graphs. Source checks focus on specific inputs used by the
  repository's own setup and smoke paths.
- Expansion to entirely new cloud providers, GPU-platform families, or workload categories is currently frozen while the existing baseline is completed and stabilized. The already-planned experimental AMD DevCloud path remains in scope.
- Acting as a general unofficial ROCm platform-enablement layer:
    - Narrow unsupported-platform experiments may be used for concrete diagnostics, upstream bug reproduction, or explicitly approved compatibility investigations.
    - An isolated successful build, JIT kernel, example, or smoke test does not create a baseline support promise, maintenance obligation, or precedent for additional unsupported platform combinations.
    - The existing Azure `gfx1101` hipCollections diagnostic patch and optional CuPy `gfx1100` fallback with a manual HSA override are narrow exceptions, not precedents for broader unsupported-platform support.
    - Azure Pro V710 support does not currently include hipCIM, hipDF, or general RAPIDS-on-RDNA support. Such support would require sufficiently explicit and mature upstream targeting followed by deliberate adoption within this repository's scope and maintenance budget.

# Target Workloads

The projects below motivate the environment capabilities checked here. Each
repository-owned smoke exercises only a small, explicit library or runtime
contract; it does not emulate or exhaustively cover the corresponding
application. Listing a workload also does not imply that every provider or
setup tier supports every optional dependency it may require.

In this documentation, an *execution motif* is one deliberately isolated GPU
operation and data-access pattern taken from a larger applied workload. It is
useful for comparing how hardware and software stacks execute that pattern,
but it is not the complete application, an application correctness test, or a
bootstrap support guarantee. The longer-term MI300X-versus-H200 motif study is
a separate project; this repository records only the environment context that
overlaps its existing bootstrap scope.

## Public or To Be Made Public
- Custom Canny edge detection operator written with CuPy from first principles:
    - This bootstrap repository does not bundle or run that complete
      application. Its current bundled NumPy/CuPy main smoke test checks
      boolean-mask indexing and paired multi-axis integer advanced-index
      gathering, both with normally allocated results, alongside the documented
      custom-kernel and numerical checks.
    - That bundled smoke test does not currently call NumPy or CuPy `take`
      explicitly or validate a take-style gather into preallocated output
      storage. The separate Canny operator is already transitioning to explicit
      NumPy/CuPy take usage. The packaged hipCIM smoke is an independent
      end-to-end comparison of upstream cuCIM Canny with scikit-image Canny,
      not execution of the custom application.
- ResNet-50 vs ViT-B/16 classification and resource usage performance project
- ComfyUI 2D image generation:
    - FLUX.1 and FLUX.2 models at the `[dev]` tier or a less
      resource-intensive tier. This family-level scope does not promise that
      every included model fits or runs on every provider. FLUX.1 `[dev]` FP8
      remains the repository's current implemented validation path.
- Ollama-powered LLM inferencing:
    - Use **local** `open-webui` install for GUI frontend, for streamlined experience and software maintenance; please see [official Open WebUI documentation](https://docs.openwebui.com/getting-started/quick-start/connect-a-provider/starting-with-ollama/) for more relevant configuration details
    - Target model families:
        - Gemma (3 and above)
        - gpt-oss (2025 version and newer)
        - Mistral Small (3 and above)
        - (optionally) Llama (3.3 and above)
    - Ollama is the lowest-priority target workload and is primarily intended
      for GPUs with at least 24 GB of VRAM. Its manual path is a convenience,
      not a currently automated or accepted validation gate.
    - Please see [Additional Notes](#additional-notes) sub-section for why Ollama runtime setup and validation are intentionally excluded from bootstrap scripts.
- Applied GMV aggregation:
    - Filter completed order items, derive `order_date` from `created_at`, group
      by `(order_date, category)`, and calculate `SUM(quantity * unit_price)`,
      `SUM(quantity)`, and `COUNT(*)`.
    - This workload requires hipDF. Only the experimental AMD DevCloud path is
      eligible to support it, after packaged hipDF is deliberately adopted and
      validated; it is not a current Hot Aisle, Azure, or baseline guarantee.
    - This full workload is distinct from the isolated GPU execution motif
      used to study one low-arithmetic-intensity, irregular-memory-access
      portion of hash-based GROUP BY.
- HIP micro-benches:
    - Elias Konstantinidis's mixbench
    - Hash-based GROUP BY group discovery and probing with composite keys,
      represented by cuco/hipCollections `static_set`-style insertion and
      probing. Integer-encoded composite keys may be prepared outside the
      isolated primitive's timed region.
    - The existing hipCollections `static_map` direct-aggregation and
      host-bulk `insert_or_apply` implementation remains a separate experiment,
      not the current representative execution motif.
    - (optional) gather-GEMM via Triton with scrambled row maps

## Private ONLY
- MLP with separate NumPy and CuPy implementations from first principles,
  trained with vanilla mini-batch SGD and MSE loss, with training, validation,
  and testing on the MNIST_784 dataset provided by Scikit-Learn OpenML
- Comparison of classification performance and loss curves of various custom Voice Activity Detection models implemented in PyTorch
- CUDA/HIP custom co-rank based iterative mergesort from first principles

## Additional Notes
1. Ollama is intentionally **not** installed by the bootstrap scripts:
    - Ollama installation and model pulls are manual because, as of mid-2026, models pulled from the default Ollama registry cannot be pinned to exact immutable versions.
    - There has also been documented partial coupling between Ollama runtime versions and model versions hosted on the default registry.
    - On ROCm systems, fragile driver/runtime/hardware/etc. combinations may also cause GPU hangs or other inference-time failures.  Therefore, this repository also does not treat Ollama inference as an automated bootstrap validation step.
2. High-capacity solid state storage (100GB+) is recommended for Flux-class
   and LLM model weights when configuring cloud environments.
    - The roughly 700 GB DevCloud boot filesystem is not currently known to be
      insufficient for the repository's bounded ComfyUI and manual Ollama
      paths. Actual model selections and retained checkpoints, adapters,
      outputs, quantizations, and caches determine the requirement.
    - [AMD currently advertises](https://www.amd.com/en/developer/resources/cloud-access/amd-developer-cloud.html)
      a separate 5 TB NVMe scratch disk for the single-GPU MI300X plan. This
      repository does not format or mount it and does not present it as
      persistent model storage. Ollama supports
      [choosing a model directory with `OLLAMA_MODELS`](https://github.com/ollama/ollama/blob/main/docs/faq.mdx#where-are-models-stored),
      but that does not change the provider storage lifecycle. Reconsider an
      opt-in scratch workflow only after a concrete accepted workload needs it
      and the live device and data-loss boundaries have been validated.
3. Version-stamped CuPy custom-kernel acceptance evidence:
    - On 2026-09-05, the tiny semantic and million-attempt scale `atomicCAS`/template cases passed for `int32`, `int64`, and high-range `uint64` on a Hot Aisle MI300X VF with ROCm 7.2.4, source-built CuPy 14.1.1, and NumPy 2.5.2.
    - On 2026-09-09, the same cases passed on an Azure Radeon Pro V710 MxGPU with ROCm 7.2.0, source-built CuPy 14.1.1, and NumPy 2.5.3. The direct Numba 0.67.0 smoke also confirmed that Numba selected the intended TBB threading layer.
    - The direct CuPy and Numba smokes and the complete strict main validator passed on Azure. The complete validator took approximately 2 minutes 35 seconds. These results record the tested environments rather than promising compatibility with every future image or package generation.
4. The optional source-built CuPy environment is requested during setup with `--source-built-cupy-env-setup`.
    - Requesting this environment also installs the selected oneAPI TBB libraries during the earlier APT phase, before any Python virtual environment is created.
    - When present, validation runs both the CuPy custom-kernel smoke and the Numba smoke as one complete environment check.
    - If the environment is absent, validation skips that entire check unless `--fail-on-no-source-built-cupy-env` requires it to be present.
    - The Numba smoke requires the selected threading layer to be TBB. Canny requires CuPy and Numba-relevant behavior, while the explicit TBB selection is retained for the private MLP workload's parallel CPU activation functions.
5. Cross-platform execution of a representative smoke can provide an independent portability and correctness check because different compiler, runtime, and hardware implementations may expose different hidden assumptions.
    - A CUDA-side development check does not make CUDA a supported bootstrap environment and does not substitute for ROCm acceptance.
    - Keep bootstrap coverage at the level of durable platform capabilities rather than bundling private workload regressions or reenacting historical upstream bugs.
6. Version-stamped experimental AMD DevCloud handoff evidence:
    - On 2026-09-09, the root-to-user handoff was accepted on a disposable Ubuntu 24.04 VM. Testing covered fresh account creation, the exact `*` password marker, a separate key-only SSH login, full passwordless sudo, idempotent reruns, and conservative refusal and preservation of a conflicting existing account.
    - On 2026-09-10, the root-only sudoers-rejection test passed both locally and on the disposable VM. The real ordinary-user preflight then passed from separate SSH sessions for two independently created valid users, including their home, repository access, effective required groups, and full noninteractive-sudo contract.
    - The retained root and ordinary-user clones were checked after credential-prompted HTTPS cloning. None had a configured credential helper, a standard Git credential-store file, or credentials embedded in the origin URL.
    - These results establish the initial account handoff and preflight behavior only; they do not establish ROCm, GPU, or packaged-workload readiness on AMD DevCloud.
7. Version-stamped AMD SMI architecture-query evidence:
    - On 2026-09-10, Azure ROCm 7.2.0 with AMD SMI 26.2.1 reported an AMD Radeon Pro V710 MxGPU, native `gfx1101`, and driver 6.16.13 through `amd-smi static --gpu 0 --asic --driver --json`.
    - On the same date, Hot Aisle ROCm 7.2.4 with AMD SMI 26.2.2 reported an AMD Instinct MI300X VF, native `gfx942`, and driver 6.16.13 through the same JSON fields.
    - The common architecture query now uses AMD SMI rather than deprecated ROCm SMI. The matching field shape across those two observations supports one narrow shared parser; it does not make either provider's package names or driver version a cross-provider requirement.
8. Experimental packaged hipCIM recipe evidence:
    - As of 2026-09-10, the maintainer reports that hipCIM Canny from the ROCm 7.2.0 AMD Python index passed on the intended ROCm 7.2.3 system-stack combination.
    - This supports developing one pinned DevCloud recipe. It is not yet repository acceptance of the automated setup, the future packaged RAPIDS gate, other hipCIM functions, hipDF, or a general cross-version package matrix.
9. Version-stamped pristine AMD DevCloud evidence:
    - On 2026-09-12, an actual single-GPU Bare OS instance reported Ubuntu 24.04.4 under KVM, kernel 6.8.0-124, and AMD PCI device `1002:74b5` before AMDGPU installation.
    - The AMD device appeared as a PCI processing accelerator, with no loaded `amdgpu` module or `/dev/kfd`. A Virtio display already provided `/dev/dri`, so generic DRI-directory presence is not evidence that the AMD GPU stack is installed or ready.
    - No AMDGPU/ROCm packages, AMD repositories, matching `/opt` paths, DKMS command, or ROCm tools were detected. The DigitalOcean Ubuntu mirror and droplet-agent repository were normal provider state rather than AMD stack state.
    - UFW matched the exact shared FRESH fingerprint and the SSH session used server port 22. These observations define the initial admission fixture without pinning incidental hostname, CPU, storage, kernel patch, Ubuntu point release, mirror URL, or pending-upgrade details.
10. Version-stamped experimental AMD DevCloud driver-checkpoint evidence:
    - On 2026-09-13, the complete repository-local shell suite, its separate root-only scenario, and the applicable root handoff, separate SSH login, UFW transition, and reboot-acknowledgement checks passed on a disposable Ubuntu Server 24.04 VMware VM. That VM supplied host-side workflow evidence only, not AMDGPU or GPU evidence.
    - An actual fresh AMD DevCloud Bare OS instance then completed the root-to-user handoff, ordinary-user preflight, UFW FRESH-to-BASELINE transition, existing-package upgrade, tmux installation, acknowledged system-upgrade reboot, pinned AMD repository bootstrap, pinned AMDGPU DKMS and versioned AMD SMI installation, and acknowledged driver reboot.
    - After reboot, the running `6.8.0-124-generic` kernel reported installed DKMS module `amdgpu/6.16.13-2327507.24.04`, a loaded `amdgpu` module, `/dev/kfd` owned by the `render` group, and one AMD Instinct MI300X VF with native `gfx942` and AMD SMI driver version `6.16.13`.
    - The transitive `rocm-core7.2.3` dependency maintained `/opt/rocm` through Debian alternatives with canonical target `/opt/rocm-7.2.3`. Setup recognizes that exact link as a driver-stage artifact but continues to use the versioned root directly. A completed-state rerun skipped every prior stage and repeated the post-driver verifier successfully.
    - This acceptance establishes the experimental setup through the driver checkpoint. It does not yet establish the ROCm userland, common validator baseline, packaged RAPIDS environment, or workload readiness.
11. Version-stamped experimental AMD DevCloud common-baseline evidence:
    - On 2026-09-17, a fresh single-GPU Bare OS instance at reviewed commit `49df627` completed the root-to-user handoff, exact UFW baseline, both acknowledged reboot boundaries, pinned repository and driver stages, complete `rocm7.2.3` userland, versioned ROCm profile block, common system prerequisites, and baseline Python environment. The system upgrade changed the reported point release from Ubuntu 24.04.4 to 24.04.5 while retaining kernel `6.8.0-124-generic`.
    - The post-setup environment report observed AMDGPU DKMS `6.16.13-2327507.24.04`, AMD SMI `26.2.2.70203-90~24.04`, one AMD Instinct MI300X VF with native `gfx942`, `rocm7.2.3` `7.2.3.70203-90~24.04`, HIP `7.2.53211-c2d9476115`, Python 3.12.3, and PyTorch 2.11.0 with ROCm 7.2.
    - The common default validator passed its strict UFW and ROCm checks, HIP and hipCollections smokes, PyTorch audio/codec CPU ABI smoke, ResNet-50 and ViT-B/16 GPU forward-and-backward checks, and Triton fp16 matmul smoke. The absent optional source-built CuPy and ComfyUI environments were skipped as designed.
    - The accepted post-setup workflow is `./validate/bin/validate_main.sh` followed by the read-only `./setup/amd_devcloud/bin/amd_devcloud_acceptance_probe.sh`. Its standard output may be retained as acceptance evidence when useful; setup does not own a persistent report artifact and does not depend on creating one.
    - This acceptance establishes the experimental automated ROCm userland and common minimum baseline. It does not yet establish the packaged AMD RAPIDS environment, hipCIM correctness gate, optional hipDF components, or first-class DevCloud support.
12. Version-stamped experimental AMD DevCloud packaged-environment evidence:
    - On 2026-09-18, a fresh single-GPU Bare OS instance that began from reviewed commit `146edac` completed the optional packaged AMD RAPIDS setup. After the requirements correction, commit `c6850c5` rebuilt the packaged stage with `amd-cupy` 13.5.1, `amd-hipcim` 25.10.0, scikit-image 0.25.2, scikit-learn 1.8.0, NumPy 2.5.3, and Numba 0.67.0; `pip check` reported no broken requirements.
    - The common validator with `--fail-on-no-packaged-amd-rapids-env` passed the complete baseline plus the packaged CuPy custom-kernel, Numba/TBB, and hipCIM Canny checks. The Canny comparison disagreed on zero of 20,480 pixels, confirming the adopted zero-percent tolerance on the tested MI300X VF after the same fixture had also measured zero disagreement during CUDA-side development.
    - The read-only environment report reconfirmed Ubuntu 24.04.5, kernel `6.8.0-124-generic`, AMDGPU DKMS `6.16.13-2327507.24.04`, AMD SMI driver 6.16.13, native `gfx942`, `rocm7.2.3` `7.2.3.70203-90~24.04`, HIP `7.2.53211-c2d9476115`, and Python 3.12.3. A completed-state setup rerun recognized the UFW baseline, repeated the driver and path checks, skipped every setup and reboot stage including the packaged environment, and exited successfully.
    - This acceptance establishes the automated packaged hipCIM/CuPy environment and its strict validation gate for this experimental generation. It does not establish optional hipDF components, arbitrary ROCm/Python package combinations, or first-class DevCloud support.
13. Version-stamped experimental AMD DevCloud current-head evidence:
    - On 2026-10-04, a fresh single-GPU Ubuntu 24.04 Bare OS instance at reviewed commit `a6b6ded` completed the root-to-user handoff, a separate key-only ordinary-user SSH login, the exact UFW baseline, both acknowledged reboot boundaries, ROCm userland, the common baseline, and the packaged AMD RAPIDS environment. A completed-state rerun recognized the managed state, repeated the driver and path checks, skipped every completed setup and reboot stage, and exited successfully.
    - The acceptance probe observed Ubuntu 24.04.5, kernel `6.8.0-142-generic`, AMDGPU DKMS `6.16.13-2327507.24.04`, AMD SMI `26.2.2.70203-90~24.04`, one AMD Instinct MI300X VF with native `gfx942`, `rocm7.2.3` `7.2.3.70203-90~24.04`, HIP `7.2.53211-c2d9476115`, Python 3.12.3, and PyTorch 2.11.0 with ROCm 7.2. The packaged environment contained `amd-cupy` 13.5.1, `amd-hipcim` 25.10.0, NumPy 2.5.3, and Numba 0.68.0; `pip check` reported no broken requirements.
    - The strict common validator passed the complete baseline and packaged AMD RAPIDS gate after initial setup and again after the completed-state rerun. The packaged CuPy custom-kernel cases, Numba/TBB checks, and hipCIM Canny comparison passed; the Canny comparison disagreed on zero of 20,480 pixels.
    - Setup confirmed `/opt/rocm-7.2.3` as the pinned root, accepted command-scoped `ROCM_HOME=/opt/rocm` only while that conventional path resolved to the pinned root, and retained `/opt/rocm-7.2.3/lib` as the command-scoped loader path. The validator independently reported `/opt/rocm-7.2.3` as both its PATH-selected and canonical ROCm root. A separate SSH login after setup prepended `/opt/rocm-7.2.3/bin` to `PATH`, selected the versioned `hipconfig`, and reported `/opt/rocm-7.2.3` from `hipconfig --path`; the preexisting setup shell correctly remained unchanged.
    - A raw tmux-backed terminal transcript was retained outside the repository and its SHA-256 matched after retrieval. During the reboot workflow, termination of the SSH/tmux session left the maintainer's local XFCE Terminal 1.1.3 under Xfce 4.18 needing the local `reset` command. This is a client-terminal recovery observation, not a VM or bootstrap failure; behavior in other terminals was not tested.
    - This acceptance closes the current-head revalidation requirement for the experimental DevCloud generation. It does not establish optional hipDF components, arbitrary ROCm/Python package combinations, a download-throughput baseline, or first-class DevCloud support.
14. Version-stamped experimental AMD DevCloud provisioning evidence:
    - On 2026-10-03, `doctl` 1.177.0 authenticated an AMD SSO-backed DevCloud API token against `https://api.devcloud.amd.com`. Read-only discovery exposed the account-visible `gpu-mi300x1-192gb-devcloud` size in `atl1` at the observed price of $1.99 per hour and the `ubuntu-24-04-x64` image. These identifiers, availability, and price are an account- and date-specific receipt rather than a provider promise.
    - An explicitly confirmed `doctl` create used the discovered size, region, image, and an existing account SSH key. The separately managed existing cloud firewall was attached before SSH access. The resulting Droplet appeared in the AMD DevCloud portal at the first manual refresh approximately five to eight minutes after creation; this proves portal visibility, not the exact propagation time.
    - After the complete guest acceptance and evidence retrieval, an explicitly confirmed `doctl` delete succeeded. A subsequent API lookup of the exact Droplet returned `404`, and the Droplet was absent at the first manual portal refresh less than four minutes later. The repository did not automate either lifecycle decision.
    - The tested path made no project-management API calls and relied on the account's existing default-project placement. The canonical guide should preserve that boundary rather than request project-mutation scopes or automate project creation, selection, or reassignment. A user who needs non-default project organization must review and perform that separate provider-side operation deliberately.
    - On 2026-11-17, another fresh presentation-day lifecycle reconstructed
      the documented ROCm 7.2.3 packaged environment, passed the representative
      HIP, hipCollections, PyTorch, Triton, AMD CuPy, Numba/TBB, and hipCIM
      checks used for that workflow, and was destroyed afterward. The narrowly
      scoped temporary token was revoked provider-side and its local `doctl`
      context was removed.
    - During that teardown, the first lookup after a successful delete request
      still reported the exact Droplet as active; a later lookup returned the
      expected `404`. This establishes bounded control-plane propagation delay
      as a normal possibility, not a reason to resend deletion against another
      resource or to promise an exact disappearance interval.
15. Version-stamped AMD DevCloud split-driver compatibility evidence:
    - On 2026-10-31, the DevCloud system upgrade selected Ubuntu kernel `6.8.0-147-generic`. The previously accepted `amdgpu-dkms` `1:6.16.13.30300300-2327507.24.04` failed to build because its source called `pci_resize_resource()` with three arguments while the current Ubuntu headers required four. This is a superseding environment observation, not evidence that the earlier accepted kernels failed.
    - AMD's current [driver compatibility matrix](https://instinct.docs.amd.com/projects/amdgpu-docs/en/latest/compatibility/compatibility-matrix.html) lists AMD GPU Driver 31.60.x as compatible with ROCm 7.2.x. A controlled compatibility probe at reviewed repository commit `0dd89d8` changed only the AMDGPU source to AMD's 31.60 Noble repository, installed `amdgpu-dkms` `1:7.1.9.31600000-2407772.24.04`, and let APT resolve `amdgpu-dkms-firmware` `1:31.60.0.0.31600000-2407772.24.04`.
    - After a confirmed reboot, DKMS reported `amdgpu/7.1.9-2407772.24.04` installed for `6.8.0-147-generic`; the module loaded, `/dev/kfd` was available, and the existing `amd-smi-lib7.2.3` package reported one AMD Instinct MI300X VF with native `gfx942` and driver `7.1.9.31600000`.
    - The exact `rocm7.2.3` `7.2.3.70203-90~24.04` metapackage then installed without changing either 31.60 driver package. The repository-owned HIP smoke compiled for `gfx942`, executed on the MI300X VF, and passed. The raw `rocminfo` output was retained privately outside the repository and its SHA-256 matched after retrieval.
    - This manually recovered probe established the driver/userland compatibility needed for the update. The clean acceptance below supersedes its earlier planning limitation without turning either observed package generation into a permanent provider promise.
    - Later on 2026-10-31, an existing DevCloud Droplet was rebuilt from the account-visible Ubuntu 24.04 Bare OS image for acceptance at reviewed commit `6003e16`. The rebuild preserved the provider resource while erasing its guest disk. A token with `droplet:update` but not `droplet:admin` was refused with `403`; a separate narrowly used token with both scopes completed the rebuild. This is an observed AMD-endpoint permission contract, not authorization for automated lifecycle management.
    - The rebuilt guest began as Ubuntu 24.04.5 with kernel `6.8.0-147-generic`, AMD PCI device `1002:74b5`, no loaded `amdgpu` module, and no `/dev/kfd`. It completed the reviewed root-to-user handoff, separate ordinary-user SSH login, exact UFW baseline, system-upgrade reboot, repository bootstrap, split-driver installation, driver reboot, complete ROCm userland, common baseline, and packaged AMD RAPIDS environment. Repository checks retained the 7.2.3 ROCm and graphics sources while selecting only the 31.60 Noble AMDGPU source.
    - The acceptance probe reported `amdgpu-dkms` `1:7.1.9.31600000-2407772.24.04`, APT-resolved `amdgpu-dkms-firmware` `1:31.60.0.0.31600000-2407772.24.04`, AMD SMI `26.2.2.70203-90~24.04`, one AMD Instinct MI300X VF with native `gfx942`, `rocm7.2.3` `7.2.3.70203-90~24.04`, HIP `7.2.53211-c2d9476115`, Python 3.12.3, and PyTorch 2.11.0 with ROCm 7.2. The packaged environment contained `amd-cupy` 13.5.1, `amd-hipcim` 25.10.0, NumPy 2.5.4, and Numba 0.68.1; `pip check` reported no broken requirements.
    - The strict common validator passed the complete baseline and packaged AMD RAPIDS gate before and after a completed-state setup rerun. The rerun repeated the driver and versioned-path checks, skipped every completed setup and reboot stage, and exited successfully. Both validator runs passed the packaged CuPy custom-kernel, Numba/TBB, and hipCIM Canny checks; the Canny comparison disagreed on zero of 20,480 pixels.
    - Separate root-handoff and tmux-backed acceptance transcripts were retained outside the repository and their SHA-256 values matched after retrieval. The exact Droplet was then deleted manually, and a subsequent lookup returned `404`. This closes the split-driver acceptance requirement for the experimental DevCloud generation. It does not establish optional hipDF components, arbitrary ROCm/Python combinations, future-image compatibility, or first-class DevCloud support.
    - On 2026-11-29, Canonical's
      [CVE-2026-98432 record](https://ubuntu.com/security/CVE-2026-98432)
      classified the kernel issue as Critical and identified
      `6.8.0-149.149` as the fixed Ubuntu 24.04 GA `linux` package version.
      The accepted `6.8.0-147-generic` result remains historical compatibility
      evidence but is below that advisory-specific security floor. This made a
      later fixed-kernel acceptance necessary to prove separately that the
      selected AMDGPU generation still built, loaded, and passed the required
      workloads.
    - On 2026-12-09, a fresh Ubuntu 24.04.5 Bare OS instance began with
      `linux-image-6.8.0-149-generic` package `6.8.0-149.149`, the exact recorded
      floor. The root handoff ran at reviewed commit `8ed7e1b`; before any
      ordinary-user setup mutation, the checkout moved to corrective commit
      `ab4335f`, whose root-bootstrap implementation was unchanged. The
      conditional updater therefore retained plain-upgrade behavior: 86
      existing packages upgraded, zero new packages were installed, and the
      four newer kernel metapackages remained held back instead of advancing
      the already-secure ABI.
    - After the acknowledged system reboot, the floor check passed and AMDGPU
      31.60 DKMS built and installed successfully for `6.8.0-149-generic`.
      After the driver reboot, verification reported installed module
      `7.1.9-2407772.24.04`, one AMD Instinct MI300X VF with native `gfx942`,
      and AMD SMI driver `7.1.9.31600000`. The complete ROCm 7.2.3 baseline
      and packaged environment then installed successfully.
    - A completed-state setup rerun skipped the completed upgrade, reboot,
      repository, driver, userland, and environment stages while repeating the
      floor, driver, device, and path checks successfully. The strict validator
      passed the complete baseline and packaged AMD RAPIDS gate with
      `amd-cupy` 13.5.1 and `amd-hipcim` 25.10.0; `pip check` reported no broken
      requirements. The separate acceptance probe reconfirmed ROCm 7.2.3,
      HIP `7.2.53211-c2d9476115`, PyTorch 2.11.0 with ROCm 7.2, and NumPy 2.5.4.
    - Root-handoff and tmux-backed acceptance transcripts were retained outside
      the repository and their SHA-256 values matched after retrieval. A
      bounded credential-pattern review found no obvious retained token or
      private-key material. The exact Droplet was deleted manually and the
      immediate follow-up lookup returned `404`. This closes the
      advisory-specific fixed-kernel acceptance without promising compatibility
      with later GA ABIs or promoting DevCloud to first-class support.
    - On 2026-12-15, a fresh Ubuntu 24.04.5 Bare OS instance at reviewed
      candidate commit `c695967` began with
      `linux-image-6.8.0-149-generic` package `6.8.0-149.149`, below the
      `USN-9173-1` candidate floor. The conditional updater selected
      `--allow-new-dependencies`; after the acknowledged system reboot, the
      running image was `linux-image-6.8.0-155-generic` package
      `6.8.0-155.155`, satisfying the exact `6.8.0-151.151` minimum without
      making later GA ABIs permanently accepted.
    - That upgrade also installed `cloud-init` `26.2-0ubuntu1~24.04.3` and
      displayed a provider-created `CVE-2026-122155` remediation notice. A
      bounded read-only inspection found the public datasource represented by
      a redaction marker, the sensitive instance-data file root-owned with
      mode `0600`, and the root password locked. The bootstrap did not remove
      the provider warning or assume ownership of cloud-init configuration.
    - AMDGPU 31.60 DKMS then built and installed successfully for
      `6.8.0-155-generic`. After the acknowledged driver reboot, verification
      reported module `7.1.9-2407772.24.04`, one AMD Instinct MI300X VF with
      native `gfx942`, `/dev/kfd`, and AMD SMI driver `7.1.9.31600000`. The
      complete ROCm 7.2.3 baseline and packaged AMD RAPIDS environment
      completed successfully.
    - A fresh SSH login selected `/opt/rocm-7.2.3/bin` through the project-owned
      profile block. A completed-state rerun skipped every completed setup and
      reboot stage while repeating the kernel, driver, device, and path checks.
      The strict validator passed the complete baseline and packaged gate,
      including `amd-cupy` 13.5.1, `amd-hipcim` 25.10.0, Numba/TBB, and cuCIM
      Canny correctness; `pip check` reported no broken requirements. The
      acceptance probe reported ROCm 7.2.3, HIP `7.2.53211-c2d9476115`, and
      PyTorch 2.11.0 with ROCm 7.2.
    - Separate root-handoff and tmux-backed acceptance transcripts were
      retained outside the repository and their SHA-256 values matched after
      retrieval. A bounded high-confidence credential-pattern scan found no
      matches. The exact Droplet was deleted manually and the follow-up lookup
      returned `404`. This accepts `6.8.0-151.151` as the DevCloud
      advisory-specific minimum and provides later-ABI compatibility evidence
      for `6.8.0-155.155`; it does not promise every later GA ABI or promote
      DevCloud to first-class support. The complete manually coordinated
      lifecycle from triggered creation through confirmed deletion took
      approximately 80 to 100 minutes, including the two reboot boundaries,
      bounded cloud-init investigation, complete setup and validation, evidence
      retrieval and review, and teardown. This is a planning observation for a
      comparable acceptance round, not a setup-time or provider-performance
      guarantee.
16. Version-stamped AMDGPU DKMS monitoring evidence:
    - On 2026-12-13, the initial manually dispatched security-monitor run at
      reviewed commit `95625233d5a02db9dc366dc73285181f86544ca6` validated
      the pinned repository-bootstrap artifact and completed the build-only
      AMDGPU DKMS sentinel in about five and a half minutes.
    - The sentinel built AMDGPU DKMS `7.1.9-2407772.24.04` for the then-current
      Noble GA `6.8.0-155-generic` headers. The ephemeral hosted runner was
      booted into `7.0.0-1020-azure`, and the matching target image package was
      not installed. This confirms the intended isolated header-build behavior;
      it does not establish kernel-image, module-load, device, provider, or
      ROCm workload compatibility.
    - The same run reported `USN-9173-1` and fixed package version
      `6.8.0-151.151` as Critical GA `linux` drift above the then-accepted
      `6.8.0-149.149` floor. The expected failed advisory job reported a manual
      review trigger without preventing the independently provenance-gated
      DKMS job from running. The 2026-12-15 provider acceptance recorded above
      resolved that trigger; future monitor findings remain manual-review
      inputs rather than automatic floor changes.
17. Version-stamped source checkout audit:
    - On 2026-12-23, the configured tags resolved to
      [CuPy `v14.1.1`](https://github.com/cupy/cupy/commit/2c7c8a5d8b85fbc676012f5f03f05dd18d6469db)
      at `2c7c8a5d8b85fbc676012f5f03f05dd18d6469db`,
      [ComfyUI `v0.19.0`](https://github.com/Comfy-Org/ComfyUI/commit/acd718598eca0b944a1a7a82072a9dec40d3d4f7)
      at `acd718598eca0b944a1a7a82072a9dec40d3d4f7`, and
      [Triton `v3.6.0`](https://github.com/triton-lang/triton/commit/7c56a5e40f7fd928dfd5c72902d5def0097db73a)
      at `7c56a5e40f7fd928dfd5c72902d5def0097db73a`. The checkout checks
      use these commit IDs.
    - The CuPy tree pins four submodules from `NVIDIA/cccl`,
      `NVIDIA/jitify`, `dmlc/dlpack`, and `scipy/xsf`. The four pinned
      submodule trees contain no nested Git submodules. The inspected
      ComfyUI, Triton, hipCollections, and ROCmDS-cmake trees contain no
      Git submodules.
    - The existing ROCmDS-cmake commit
      `3d18139480d28a77ea0b2e5980f2d2317a114a91` is available at
      [`AMD-Ecosystem/ROCmDS-cmake`](https://github.com/AMD-Ecosystem/ROCmDS-cmake/commit/3d18139480d28a77ea0b2e5980f2d2317a114a91).
      GitHub redirects the old `ROCm-DS` repository URL there.
    - The hipCollections validator supplies the local ROCmDS-cmake checkout.
      That still leaves build-time inputs through CPM, including CPM.cmake
      itself and libhipcxx. The existing patch pins the libhipcxx commit,
      while the upstream CMake source can select its repository owner
      through `RAPIDS_CMAKE_ROCM_ORG`. Upstream ROCmDS-cmake can load
      CPM.cmake from a cache or download it. This audit inspected source
      metadata and CMake files. It did not run a provider build.
18. Version-stamped DevCloud repository-bootstrap upgrade evidence:
    - On 2026-12-23, the signed Noble AMDGPU 31.60 index advertised
      `amdgpu-install` `31.60.0.0.31600000-2407772.24.04`. A local APT
      simulation using the three authenticated AMD feed indexes, the
      bootstrap package's Radeon preference, and the modeled installed
      package state selected that candidate over the pinned
      `30.30.3.0.30300300-2327507.24.04` during ordinary `apt-get upgrade`.
      Marking only `amdgpu-install` held kept it back in the same simulation.
    - The experimental DevCloud setup checks that hold before the driver
      stage, including when the repository-bootstrap milestone is already
      complete. On an existing admitted guest, rerun setup before the next
      ordinary APT upgrade to apply the hold. Use `apt-mark showhold amdgpu-install`
      to inspect it.
    - For an explicitly reviewed migration, identify the target package and
      feeds before running `sudo apt-mark unhold amdgpu-install`. Make the
      reviewed package and source transition together. A rerun of the old
      recipe reapplies the hold while the old package and feeds still match,
      and refuses a changed generation through the existing admission checks.
      The simulation did not upgrade a live DevCloud guest.
19. Version-stamped initial pip bootstrap evidence:
    - On 2026-12-23, the public Ubuntu 24.04 wheel
      `python3-pip-whl` `24.0+dfsg-1ubuntu1.3` was older than the Noble fix
      Canonical lists in [USN-9852-1](https://ubuntu.com/security/notices/USN-9852-1).
      Setup uses that seed only for offline installation of the reviewed
      replacement, [pip 26.3.1](https://pypi.org/project/pip/26.3.1/#files).
      The wheel matched PyPI's digest and its displayed publish attestation
      for `pypa/pip`.
    - The extracted Ubuntu `python3-virtualenv` `20.25.0+ds-2` seeded
      pip 24.0 on Python 3.12. The local wheel installed without an index,
      and pip 26.3.1 rejected a test HTTPS endpoint until its CA was supplied
      through a process-scoped OpenSSL CA file. This was a local bootstrap
      and certificate check.
20. Version-stamped Python dependency audit on 2026-12-23:
    - CPython 3.12 wheel-only resolver probes covered the common PyPI
      requirements, the requirements for source-built CuPy, and the reviewed
      ComfyUI requirements with the project's Torch version constraints. The
      ComfyUI probe used PyPI wheel metadata for the dependency comparison.
      The review also used a prior DevCloud packaged RAPIDS report with both
      AMD wheels and inspected the pinned vendor Torch wheel metadata
      separately. These are resolver and metadata observations.
      The pinned CuPy build manifest listed setuptools, wheel, Cython and
      NumPy as its direct isolated build requirements.
    - Requests declared `certifi>=2023.5.7` and the probes selected
      `certifi 2026.11.20`. HTTP and font tooling advertised optional Brotli
      extras, with some minimums allowing affected releases. None of the
      probed configurations selected Brotli. The common
      [constraints](setup/common/etc/python_security_constraints.txt) apply
      the fixed floors of [certifi 2026.10.18](https://github.com/advisories/GHSA-6q48-6c7w-9gw2)
      and [Brotli 1.2.1](https://github.com/advisories/GHSA-9v8h-qqgm-4m35)
      when selected. The reviewed bootstrap pip contains its own certifi
      2026.10.23 bundle. Dry runs with the floors preserved fresh package
      selections and rejected explicit requests for affected versions.
      Existing completed setup stages require separate inventory and remediation.
    - OSV reported findings for Pillow, setuptools, and Torch among 211
      package-version pairs drawn from the resolver reports. The observed
      [setuptools macOS](https://github.com/advisories/GHSA-h35f-9h28-mq5c)
      and [Windows](https://github.com/advisories/GHSA-xmj3-9gf7-h52w)
      findings concern platform-specific paths outside this Ubuntu recipe.
      The selected vendor Torch 2.11.0 wheel requires `setuptools<82`.
      Pillow's reviewed advisory had no fixed release at the time. The
      advisory's affected ImageMath operation was not found in repository
      smokes. Torch's fixed release also changes the required Triton version.
      The next note records the follow-up review.
21. Python workload and ROCm wheel review on 2026-12-31:
    - The [Torch advisory](https://github.com/advisories/GHSA-rrmf-rvhw-rf47)
      covers the pinned 2.11.0 and lists 2.13.0 as fixed. A static search
      found no direct `torch.jit.script` call in the audio/codec or vision
      smokes, the Triton matmul tutorial, or the reviewed ComfyUI v0.19.0
      Python tree. The tutorial uses `triton.jit`. The same ComfyUI search
      found no direct Pillow `ImageMath` use. These checks leave indirect
      calls and third-party extensions unassessed.
    - All three setup paths use the ROCm 7.2 wheel index. For Linux x86-64
      CPython 3.12, [Torch 2.13.0 and torchvision 0.28.0](https://pytorch.org/get-started/previous-versions/#v2130)
      are available together. Torch requires `triton-rocm==3.7.1`. The upstream
      [torchaudio 2.11.0](https://docs.pytorch.org/audio/stable/installation.html)
      and [CPU TorchCodec 0.12.0](https://github.com/meta-pytorch/torchcodec/releases/tag/v0.12.0)
      stable ABI contracts make them candidates for the audio smoke.
      The existing headless tutorial patch passed `git apply --check` at
      [Triton v3.7.1](https://github.com/triton-lang/triton/commit/f797708c0626e5f9840ca5b0a98790e2c7cb09ad).
    - Using the vendor wheel metadata in a fresh environment model, pip
      26.3.1 selected `setuptools 78.1.0` for both Torch generations. The
      [PackageIndex advisory](https://github.com/pypa/setuptools/security/advisories/GHSA-5rjg-fvgr-3xxf)
      lists 78.1.1 as fixed. The ROCm 7.2 index alone could not satisfy
      that floor. A separate PyPI selection before the vendor stages chose
      81.0.0 with Torch 2.11's `<82` bound and 84.2.1 for Torch 2.13.
      Wheel-only pip dry runs with those selections passed the modeled ROCm,
      CPU TorchCodec, common PyPI, and optional ComfyUI stages and their
      metadata consistency checks. Native ABI and GPU validation remain open.

# TODOs

The current backlog prioritizes AMD DevCloud work ahead of Azure follow-up
to fit maintainer bandwidth. DevCloud remains experimental and Azure remains
an optional supported provider. Keep Azure work queued for the next
appropriate opportunity, including items that can share an Azure acceptance
round.

## Current Focus

### Supply-Chain Hardening

- [ ] Follow up on concrete Python dependency audit findings:
    - Recheck [Pillow GHSA-rr9w-vmjp-9cg9](https://github.com/advisories/GHSA-rr9w-vmjp-9cg9)
      when a fixed wheel is published. Recheck the baseline and optional
      ComfyUI resolutions before adopting a floor.
    - On the next applicable acceptance run, record the base environment's
      setuptools and Torch versions and run `pip check` after setup. For a
      retained environment, inspect the installed versions before deciding
      whether it needs separate remediation. See the [setup guarantees](#guarantees).
    - Before accepting the [Torch update](https://github.com/advisories/GHSA-rrmf-rvhw-rf47)
      evaluated in note 21, align the Triton tutorial checkout with its wheel.
      Run the audio/codec CPU ABI, vision GPU forward and backward, and Triton
      matmul checks on the applicable Hot Aisle, DevCloud, and Azure generations.
      Check the optional ComfyUI workflow on the providers that offer it.
    - For future floors, check resolved packages for each affected recipe
      and use constraints for demonstrated needs. Preserve ordinary
      dependency resolution and avoid a general vulnerability resolver.

### Public Release Readiness

- [x] Perform one bounded public-release audit of the current tree and reachable Git history:
    - No committed credentials, tokens, private keys, private URLs, unintended personal data, unredacted logs, environment artifacts, private application or coursework code, or unexplained binary files were found.
    - Included patches and derived workflow material have documented upstream provenance and licensing treatment. Public support claims and the issue-only external review policy remain consistent with the repository contract.
    - Existing Git author metadata includes the maintainer's institutional email address; the maintainer reviewed and accepted that disclosure, so no history rewrite is required.
    - This was a concrete release checkpoint, not a speculative forensic review or precedent for routine history rewriting. A future history rewrite still requires an actual finding.

### Hot Aisle CLI Provisioning and Teardown

- [ ] Document and validate manual provisioning and teardown of a single-GPU
  Hot Aisle MI300X VM using the
  [official Hot Aisle CLI](https://github.com/hotaisle/hotaisle-cli).
    - Cover Ubuntu and NixOS as the initial CLI client systems. Record the
      tested client OS and CLI versions, including a reproducible NixOS
      client setup that another tester can run. The GPU guest follows the
      [Ubuntu Hot Aisle quick start](setup/hot_aisle/README.md).
    - Cover CLI installation and provenance, authentication, team and offer
      selection, and SSH key registration. Verify SSH access, complete the
      guest setup and validation, and retrieve results before teardown.
    - Keep paid lifecycle actions manual. Confirm the exact VM and team
      before deletion, then verify removal through the CLI. Record dated
      end-to-end results for both client systems before claiming support.
    - Once the CLI instructions and Ubuntu guest guide cover the full lifecycle,
      ask the engineer who runs NixOS natively whether she would test the
      full path from provisioning through teardown on her NixOS controller.
      Agree on paid VM use first.
      Request the commit, client versions, setup and validation results,
      any manual workarounds, and confirmation of teardown in a redacted report.
    - Use that handoff to ask separately about
      [macOS controller maintenance](#conditional-documentation-maintenance).

### Recovery and Resumability

- [ ] Document recovery from a failed setup stage:
    - Inspect and resolve the original error.
    - Start with inexpensive, read-only inspection and the narrowest reversible
      recovery that can address the failed stage. Distinguish required recovery
      from optional diagnostics, and do not assume spare hardware or a fresh
      paid-cloud deployment when preserved state can answer the question.
    - Identify the virtual environment, repository clone, or other artifacts owned by the failed stage.
    - Delete stage-owned artifacts only when rebuilding them is necessary.
    - Delete only the relevant completed or pending marker when the documented recovery procedure specifically requires it.
    - Rerun the setup script so completed stages remain skipped.
    - Document the exact marker and artifact locations instead of recommending broad directory deletion.

- [ ] Document approximate setup and validation times:
    - Minimal setup and validation on Hot Aisle MI300X.
    - Full setup and validation on Hot Aisle MI300X.
    - Present these as rough observations rather than guarantees.

- [ ] Add a local regression test for the shared UFW initializer. Use command
  doubles to verify that CUSTOM is reported and setup continues, UNKNOWN is
  reported and setup stops, and neither state issues firewall mutation
  commands. Verify that FRESH applies the TCP/22 rule and default policies in
  the reviewed order before enabling UFW. Keep the existing classifier tests
  and follow the [UFW safety contract](AGENT_REFERENCE.md#ufw-safety-contract).

### Deferred Source Verification Investigations

- [ ] Assess effective Git URLs when configuration rewrites or server
  redirects affect the repository's own clone commands. Keep any enforcement
  scoped to those commands and their reviewed repositories.
- [ ] Trace which CPM and libhipcxx inputs the pinned hipCollections smoke
  actually fetches or loads. Record their effective origins, revisions, and
  existing integrity checks before deciding whether any additional
  enforcement is warranted. Preserve the reviewed libhipcxx commit pin.

### Deferred Experimental DevCloud Extensions

- [ ] Add an explicit `--experimental-minimal-rocm` DevCloud setup mode without
  changing the complete common minimum baseline default:
    - Stop only after the exact repository bootstrap, AMDGPU DKMS and
      APT-resolved firmware, versioned AMD SMI and required ROCm core, driver
      reboot, and complete post-driver verifier have succeeded.
    - Reuse the conservatively recognized driver-installed state rather than
      creating an unrelated partial-stack recipe.
    - Describe the result only as driver, device, and AMD SMI readiness for
      separately supplied compatible software. It does not provide the full
      ROCm userland, run the repository's HIP workload smoke, or establish that
      Ollama works.
    - Keep Ollama installation, model acquisition, inference validation, and
      AMD SMI-assisted VRAM investigation manual. Do not add a userland-only
      setup mode.
- [ ] Add a supplementary native-Windows control-client path to the AMD
  DevCloud provisioning guide after exercising it on an identified Windows
  and PowerShell generation:
    - Use native PowerShell, Windows OpenSSH, and PowerShell-native JSON
      handling; do not require WSL or `jq` merely to provision and access the
      Linux guest.
    - Preserve the same token, API-endpoint, SSH-key, firewall, manual
      lifecycle, and credential-handling boundaries as the canonical Ubuntu
      path.
    - Keep the instructions DevCloud-specific. Do not claim equivalent Azure
      or Hot Aisle workflows without separate setup and acceptance evidence.

### Optional MLP Environment

- [ ] Investigate a separate optional MLP-specific environment on Hot Aisle
  and AMD DevCloud MI300X generations that independently identify an Intel
  Xeon host at setup time:
    - [Hot Aisle currently publishes](https://hotaisle.xyz/compute) Intel Xeon
      Platinum 8470 and 8462Y+ options for its MI300X systems. Treat this as a
      current provider observation, probe the actual VM CPU, and accept the
      environment separately on each provider generation instead of turning
      that hardware description into a permanent promise.
    - Select an exact reviewed Intel package source and version for
      oneMKL-backed NumPy, and build an exact reviewed stable CuPy tag or commit
      from its canonical source. Source building provides control over the
      selected CuPy release without depending on the `amd-cupy` release cadence;
      it must not chase a moving latest release.
    - Include only the other direct packages required by the existing private
      NumPy/CuPy MLP, keep the full benchmark and its evidence in the private
      project, and add only bounded functional environment smokes here.
    - Design a repository-owned, generation-keyed compatible CuPy wheel cache
      so repeated setup need not redownload and rebuild the same source. Cover
      the selected source, Python ABI, ROCm, GPU architecture, build inputs,
      and platform in its acceptance contract without creating a generic
      wheelhouse or cross-generation promise.
    - Keep this environment optional and separate from the common baseline and
      packaged AMD RAPIDS environment. Preserve explicit Hot Aisle and
      DevCloud orchestration while sharing only suitable primitives, and do not
      generalize oneMKL installation to workloads that have no demonstrated
      need for it.

### Optional ComfyUI Attention

- [ ] Evaluate [xFormers](https://github.com/facebookresearch/xformers) with
  [MSLK](https://github.com/meta-pytorch/MSLK) for optional ComfyUI validation
  on every MI300X (`gfx942`) provider, including Hot Aisle and experimental
  AMD DevCloud. Evaluate each provider separately.
    - On DevCloud, first establish an opt-in ComfyUI setup and matching
      strict validation path against the common minimum baseline. Keep
      ComfyUI optional and verify the baseline workflow before adding xFormers.
    - Check the reviewed ComfyUI revision, Python ABI, Torch and ROCm generation
      against the selected xFormers and MSLK releases. Verify package origins,
      dependency resolution, and any isolated build requirements. Preserve
      the provider's Torch wheels and the default ComfyUI path.
    - On each provider, run the [FLUX.1 \[dev\] FP8 workflow](setup/hot_aisle/README.md#optional-manual-comfyui-check)
      with the same seed and settings for the
      `--disable-xformers` baseline and the opt-in candidate. Confirm which
      attention implementation and GPU kernel actually ran, detect fallback,
      and check that both runs produce a usable image.
    - Record versions, workflow settings, and dispatch evidence so a separate
      H200 versus MI300X benchmark can reuse the recipe. Keep performance
      comparisons outside this repository. If adopted, pair the optional
      setup choice with a matching strict validation check.

## Known Compatibility Notes

### Hot Aisle System Updates

- [ ] Document that some Hot Aisle VM images may require user confirmation during `apt-get upgrade` because of preinstalled kernel upgrades.
    - Revalidate this behavior against the current noninteractive upgrade logic before publishing the note.

### hipDF

- [ ] Document why hipDF source builds are excluded from the supported bootstrap:
    - Local testing found compatibility failures across newer ROCm ecosystem combinations.
    - Installing an older ROCm stack over provider-installed ROCm libraries risks package conflicts or package stomping.
    - Forward-porting hipDF and maintaining downstream compatibility patches is outside the repository's scope.
    - Keep packaged hipDF validation as a possible later extension of the explicitly aligned experimental AMD DevCloud path, separate from the supported Hot Aisle and Azure baseline.

- [ ] Adopt packaged hipDF later within the experimental DevCloud environment when a concrete workload needs it:
    - Keep its direct requirements and ROCm 7.2.3 AMD Python index separate from the ROCm 7.2.0 hipCIM/CuPy requirements input.
    - Resolve the more patch-sensitive hipDF group first and the hipCIM/CuPy group second, using ordinary dependency metadata for both, followed by `pip check` and complete workload validation. This tested ordering is not a claim of general index interoperability or wheel provenance. If the later operation breaks hipDF, fail and revisit demonstrated constraints rather than using `--no-deps` or mirroring the transitive closure.
    - Packaged hipDF may join the broader RAPIDS gate when that keeps orchestration simpler. Do not source-build or forward-port hipDF, create a compatibility solver, or require feature parity with Hot Aisle and Azure.

## CuPy Build and Architecture Behavior

- [ ] Revalidate conventional CuPy ROCm-root selection on the next applicable
  Hot Aisle acceptance round:
    - Confirm the source build uses command-scoped `ROCM_HOME=/opt/rocm` only after it resolves to the `hipconfig`-selected canonical root.
    - This verifies alignment with [upstream CuPy's conventional-path recommendation](https://docs.cupy.dev/en/v14.1.1/install.html#using-cupy-on-amd-gpu-experimental) and [AMD's corresponding ROCm CuPy-fork build guidance](https://rocm.docs.amd.com/projects/hipDF/en/docs-25.10/install/BUILD.html); it does not make `/opt/rocm` a general unverified runtime selector.

- [ ] Document why Hot Aisle builds CuPy from source:
    - Prebuilt wheels may lack adequate coverage for the selected ROCm or GPU
      generation.
    - The source build uses the native detected HIP architecture by default.

## Expected Warnings and Optional Utilities

### Hugging Face Hub

- [ ] Document that unauthenticated Hugging Face Hub warnings are expected:
    - Environment setup does not assume that the user will provide an API token.
    - Users may configure a token manually after considering the security implications of storing credentials on a cloud VM.
    - Include the optional `hf-cli` skill hint when it accompanies the same
      unauthenticated download path; it does not establish a missing bootstrap
      dependency.

### fastfetch

- [ ] After the DevCloud guest and Hot Aisle quick starts are complete, decide
  whether DevCloud should offer the optional fastfetch GitHub-release path.
  If adopted, reuse the reviewed release pin and package filename from the
  existing Azure path.

## Project Information

- [ ] Add a note that links to custom public projects will be added when those projects are ready to be showcased with this repository.

## Conditional Documentation Maintenance

- [ ] Add structured validation receipt output, including the shared UFW classification, after a common summary and reporting design is justified.

- [ ] Before accepting a Hot Aisle macOS controller path, decide who can
  maintain and retest it on native hardware:
    - Ask the engineer who offered the client guide whether she would own
      macOS-specific updates and repeat end-to-end checks after relevant
      CLI or guide changes. The current maintainer lacks regular Mac access.
    - Agree on review responsibility and what happens if test access ends.
      Decide separately whether to authorize a maintainer role or a narrowly
      scoped pull request exception. Until explicitly approved, use the
      [issue-only policy](CONTRIBUTING.md) for test reports and feedback.

- [ ] If the maintainer explicitly decides to permit additional maintainers, document a lightweight maintainer role and selection policy:
    - Treat demonstrated collaboration, access to enough cloud resources for meaningful validation, and relevant ROCm, GPU, Linux, cloud, or workload experience as candidate considerations rather than current acceptance criteria.
    - Keep important project knowledge and decisions reconstructible from the repository rather than private conversations or one maintainer's memory.
    - Do not create governance machinery before the role and actual need are approved.

- [ ] If recurring in-scope remote HIP/C++ development demonstrates a need, evaluate optional provider-aware clangd setup guidance:
    - Determine how clangd should use the provider or system ROCm installation before deciding whether bootstrap automation is justified.
    - Treat it as an optional developer convenience rather than a baseline capability or validation gate unless a later supported workflow proves otherwise.
    - Do not promise it for every provider. The separate MI300X-versus-H200 execution-motif study does not currently create a tooling requirement for this repository.

- [ ] Add a linked table of contents if the README becomes too long to navigate comfortably.

## Azure Follow-up

### Quick Start and Timing

- [ ] Add Azure Pro V710 setup and validation instructions after the Hot
  Aisle common-use path is established.
- [ ] Record rough setup and validation times for minimal and full Azure Pro
  V710 setups.

### ComfyUI

- [ ] Revalidate and document the `filelock` shutdown warning observed with ComfyUI version 0.19.0 on Azure Pro V710:
    - An `Exception ignored ImportError` message may appear when stopping ComfyUI with `CTRL+C`.
    - Previous testing found no resulting corruption of model weights or workflows.
    - Users should still save open workflows before exiting the Web UI or stopping the server.
    - Confirm that the [linked upstream issue comment](https://github.com/Comfy-Org/ComfyUI/issues/12846#issuecomment-4029573105) still supports describing this as harmless Python dependency noise.

### Azure PyTorch Attention

- [ ] Document the experimental attention warning emitted by PyTorch 2.11.x on Azure Pro V710.
    - Explain that the repository intentionally leaves the experimental attention implementation disabled by default.
    - Treat enabling it as an optional per-workload experiment.

### Azure PyTorch BLAS Selection

- [ ] On the next applicable Azure Pro V710 acceptance round, inspect
  PyTorch's default BLAS backend and test command-scoped
  `TORCH_BLAS_PREFER_HIPBLASLT=1` on the existing FLUX.1 `[dev]` workflow:
    - A local Radeon PRO W7700 `gfx1101` testbed measured a modest improvement
      for that workload, but this is an investigation lead rather than Azure
      evidence or a universal performance claim.
    - Do not enable the variable by default or infer Azure SR-IOV, firmware,
      image, or driver behavior from the local testbed.

### Azure Non-Root System Log Access

- [ ] Audit whether the ordinary Azure bootstrap user can inspect system logs needed for routine ROCm and cloud debugging without routinely using sudo:
    - Test the required `journalctl` access on the current Azure image.
    - Treat non-root log access as the behavioral requirement rather than assuming a particular group is sufficient.
    - Inspect the current group and ACL behavior; do not assume membership in `adm` alone solves it.
    - Keep this as a bounded permissions audit rather than a general Linux authorization framework.

### Azure CuPy Build and Architecture Behavior

- [ ] Revalidate conventional CuPy ROCm-root selection on the next applicable
  Azure acceptance round. Apply the same
  [source-build check](#cupy-build-and-architecture-behavior) as Hot Aisle.
- [ ] Document why Azure builds CuPy from source, including prebuilt wheel
  coverage for `gfx1101` and native architecture selection by default.

- [ ] Document `CUPY_BUILD_GFX11_FALLBACK=1`:
    - When the native architecture is `gfx1101`, this option also builds CuPy for `gfx1100`.
    - This makes an optional `HSA_OVERRIDE_GFX_VERSION=11.0.0` experiment possible because the required `gfx1100` code objects are present.
    - Without compatible code objects, using the override may cause a segmentation fault or another runtime failure.
    - Never enable the HSA override by default.

- [ ] Document the motivation and limits of the `gfx1100` fallback:
    - Some tested `gfx1101` problem shapes selected substantially slower native rocBLAS or hipBLAS kernels.
    - Treat override-assisted results as optional compatibility or performance experiments, not baseline validation results.
    - Do not promise that the override improves every workload.

- [ ] Document the automated validation boundary:
    - Default validation does not set `HSA_OVERRIDE_GFX_VERSION=11.0.0` automatically.
    - The main validator refuses to run when it inherits a non-empty `HSA_OVERRIDE_GFX_VERSION`, so its results remain native baseline validation.
    - Validation of the dual-target build is left to the user because there is currently no known documented and reliable way to independently determine, from the resulting CuPy build itself, which HIP architectures were compiled into it.
    - Document how users can manually run `cupy_numpy_smoke.py` with the override as a runtime sanity check.
    - Make clear that this manual check confirms only whether the tested workload runs successfully. It does not independently enumerate or verify every architecture compiled into CuPy.
    - Warn that running with an incompatible override may cause a segmentation fault or another runtime failure.

- [ ] Document the exact architecture scope of the dual-target build:
    - `CUPY_BUILD_GFX11_FALLBACK=1` adds `gfx1100` only when the detected native architecture is `gfx1101`.
    - Other RDNA 3 targets, including discrete GPU targets such as `gfx1102` and integrated GPU targets such as `gfx1103` and `gfx1104`, do not receive the same dual-target build behavior.
    - There are no equivalent fallback environment variables for those targets or for other architecture families.
    - Broader support for these architectures in newer ROCm releases does not imply support by this repository's CuPy build logic.
    - This repository currently limits the fallback behavior to the validated Azure Pro V710 `gfx1101` use case.
    - Supporting additional targets remains subject to the scope freeze and requires a validated repository use case rather than being added solely for architecture-family symmetry.

### fastfetch

- [ ] Document the fastfetch validation boundary:
    - Azure users may optionally install fastfetch from an official GitHub release during setup.
    - fastfetch is not required by any supported workload, so the main validation script does not validate it.
    - Users can run `fastfetch` manually to confirm the optional installation.

# LLM Assistance Usage Disclaimer

- All code and documentation in this repository were drafted with assistance from ChatGPT and Gemini models publicly available circa 2026. Architecture, support boundaries, semantics, interfaces, invariants, acceptance or rejection decisions, and final integration approval remain human-owned.
- Human review is contract-first and risk-weighted. It includes deeper inspection of high-risk behavior and selective implementation review supported by tests and behavioral summaries; it does not claim exhaustive line-by-line inspection of every agent-assisted change.
- This disclosure provides transparency about the development process; it is not by itself proof of originality, complete provenance, or license compliance.
- Reports of suspected similarity to third-party material or licensing concerns are welcome so that affected code or documentation can be reviewed and, when appropriate, replaced.
