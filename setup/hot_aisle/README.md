# Hot Aisle MI300X guest quick start

Start on an already provisioned single-GPU Hot Aisle MI300X VM with Ubuntu
24.04 and the provider ROCm 7.2 userland. Connect over SSH on TCP/22 as an
ordinary user with sudo access. Have Bash and a checkout of this repository
on the VM, with the provider's `rocminfo` and `hipconfig` available on `PATH`.
The live setup needs network access to its APT and Python package sources.
Run setup and validation as the same guest user from the checkout. The
top-level README records the
[support boundaries](../../README.md#guarantees) and
[dated environment observations](../../README.md#additional-notes).

## Preview and run setup

```bash
./setup/hot_aisle/bin/hot_aisle_env_setup.sh --show-plan-only
./setup/hot_aisle/bin/hot_aisle_env_setup.sh
```

The first command previews the stages without sudo, setup changes, or live
provider checks. The second checks the actual OS and ROCm installation before
running setup. Add any of these options to both commands to preview and run
the same configuration.

| Setup option | Effect |
| --- | --- |
| `--source-built-cupy-env-setup` | Installs the selected Intel oneAPI TBB packages and builds the separate CuPy and Numba environment. |
| `--comfyui-addons-setup` | Checks out the reviewed ComfyUI revision and installs its requirements in the base deep-learning environment. |
| `--disable-fastfetch-ppa` | Disables the optional fastfetch PPA. Setup also takes this path when its reachability check fails. |

Setup updates system packages and installs tmux before the intentional reboot.
Expect SSH to disconnect. After the VM is back, reconnect as the same user,
then start or attach to a named tmux session on the VM.

```bash
tmux new-session -A -s rocm-setup
```

Inside tmux, return to the same checkout and rerun the setup command with the
same options. Setup observes the new boot ID, skips completed stages, and
continues into the post-reboot package and Python stages. If SSH drops again
while those stages are running, reconnect and use the same tmux command to
reattach. To detach deliberately, press `Ctrl-b`, then `d`.

## Run the validator

Run the validator only after live setup completes, including the post-reboot
rerun. The validator requires the system packages and base deep-learning
virtual environment created by setup. From the checkout root, use a fresh
shell with `hipconfig` on `PATH` and `HSA_OVERRIDE_GFX_VERSION` unset.

```bash
./validate/bin/validate_main.sh
```

The validator checks UFW, selects ROCm for its own process, and runs the
baseline workload smokes. Optional environments are checked when present.
After requesting source-built CuPy or ComfyUI at setup, add the corresponding
strict flag to catch a missing environment.

| Validation option | Effect |
| --- | --- |
| `--fail-on-no-source-built-cupy-env` | Requires the source-built CuPy environment and runs its CuPy and Numba checks. |
| `--fail-on-no-comfyui` | Requires the ComfyUI checkout and prepares the pinned FLUX.1 checkpoint and workflow for the manual check below. |
| `--relax-ufw-checks` | Reports the firewall classification without requiring the project baseline. Use this for an intentionally different firewall configuration. |
| `--skip-ufw-checks` | Skips firewall validation. This option is mutually exclusive with `--relax-ufw-checks`. |

The validator also lists `--fail-on-no-packaged-amd-rapids-env`. That
environment belongs to the experimental AMD DevCloud recipe.

## Optional manual Ollama check

Ollama's [Linux quick install](https://docs.ollama.com/linux#install) pipes a
downloaded installer into a shell. That is convenient, but it runs whatever the
URL serves at the time, before you can inspect it. For this VM, use the
upstream release archives and check them before extracting. Read the download
commands and confirm the release, asset names, and digests before pasting them.

This example uses the Linux x86-64 base and ROCm archives from
[Ollama v0.40.25](https://github.com/ollama/ollama/releases/tag/v0.40.25).
For a different release, update the tag and both SHA-256 values together using
that release's asset list. The published digests verify the downloaded bytes
against that list, which comes from the same release source.

Run the example on the VM as your ordinary user after setup. It needs
`curl`, `sha256sum`, `tar`, and `zstd`. If `zstd` is missing, install it
from Ubuntu APT. Allow space for both archives, the extracted binaries and
libraries, and the model. The example uses a fresh user-owned install directory
and leaves the provider ROCm installation in place.

```bash
(
    set -e
    download_dir="$(mktemp -d -- "${TMPDIR:-/tmp}/ollama-download.XXXXXX")"
    cd -- "$download_dir"
    release_url=https://github.com/ollama/ollama/releases/download/v0.40.25
    curl_opts=(--disable --fail --silent --show-error --proto '=https')

    for asset in ollama-linux-amd64.tar.zst ollama-linux-amd64-rocm.tar.zst; do
        redirect="$(curl "${curl_opts[@]}" --head --output /dev/null \
            --write-out '%{http_code} %{redirect_url}' "$release_url/$asset")"
        case "$redirect" in
            "302 https://release-assets.githubusercontent.com/"*) ;;
            *) printf 'Unexpected download redirect for %s\n' "$asset" >&2; exit 1 ;;
        esac
        status="$(curl "${curl_opts[@]}" --output "$asset" \
            --write-out '%{http_code}' "${redirect#302 }")"
        if [ "$status" != 200 ]; then
            printf 'Unexpected download status for %s: %s\n' "$asset" "$status" >&2
            exit 1
        fi
    done

    sha256sum --check <<'SHA256'
48dae470e2cf4a5d42d36dcf8a9364facef4bd277bf2a7a5e7518a9991d4ef99  ollama-linux-amd64.tar.zst
7f2078a8515bfb6f01a272469e012e602ac6957e05c4b136e44c755f5ad5b265  ollama-linux-amd64-rocm.tar.zst
SHA256

    mkdir -p "$HOME/.local"
    mkdir "$HOME/.local/ollama-rocm"
    tar --zstd -xf ollama-linux-amd64.tar.zst -C "$HOME/.local/ollama-rocm"
    tar --zstd -xf ollama-linux-amd64-rocm.tar.zst -C "$HOME/.local/ollama-rocm"
    printf 'Downloaded archives are in %s\n' "$PWD"
)
```

Start the server in one guest terminal, or use the optional user service
below. Both bind to loopback.

```bash
OLLAMA_HOST=127.0.0.1:11434 "$HOME/.local/ollama-rocm/bin/ollama" serve
```

In another guest terminal, prefer [Gemma 3 12B](https://ollama.com/library/gemma3:12b)
for the initial inference check on this datacenter GPU. Check
the `PROCESSOR` column while the model is loaded. A generated response together
with GPU placement establishes that this run used the GPU. The registry tag is
mutable. Record the runtime version, model ID, and reported CPU/GPU split
with any result. [Ollama GPU placement reference](https://docs.ollama.com/faq#how-can-i-tell-if-my-model-was-loaded-onto-the-gpu)

```bash
export OLLAMA_HOST=127.0.0.1:11434
"$HOME/.local/ollama-rocm/bin/ollama" --version
"$HOME/.local/ollama-rocm/bin/ollama" run gemma3:12b "In one sentence, what is a datacenter graphics card used for?"
"$HOME/.local/ollama-rocm/bin/ollama" ps
```

### Optional Ollama user service

The [example user unit](../common/etc/ollama-rocm.service.example) uses the
binary from the manual install and restarts it after a failure. It runs as
your guest user and uses that user's GPU permissions and model storage.
Close the foreground server before starting the service so it can bind to
port 11434. From the checkout root on the VM, inspect the example, then
install and start it as your ordinary user.

```bash
unit_dir="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user"
mkdir -p "$unit_dir"
cp -i setup/common/etc/ollama-rocm.service.example "$unit_dir/ollama-rocm.service"
systemctl --user daemon-reload
systemctl --user start ollama-rocm.service
systemctl --user status ollama-rocm.service
```

Use the same inference check above with the service running. Read logs with
`journalctl --user -u ollama-rocm.service` and stop the service with
`systemctl --user stop ollama-rocm.service`. To start it automatically when
your user manager starts, run `systemctl --user enable ollama-rocm.service`.
Starting at boot before login or running after the last logout may require
user lingering, which is a separate VM policy decision.

The existing [keep-alive example](../common/etc/ollama-systemd.override.conf.example)
is an optional drop-in. It keeps models loaded indefinitely, which can tie up
GPU memory. To opt in, run from the checkout root with `unit_dir` set as above.

```bash
mkdir -p "$unit_dir/ollama-rocm.service.d"
cp -i setup/common/etc/ollama-systemd.override.conf.example \
    "$unit_dir/ollama-rocm.service.d/keep-alive.conf"
systemctl --user daemon-reload
systemctl --user restart ollama-rocm.service
```

## Optional manual ComfyUI check

After setup with `--comfyui-addons-setup`, run
`./validate/bin/validate_main.sh --fail-on-no-comfyui` from the checkout.
Allow space for the checkpoint download and review the
[model terms](https://huggingface.co/Comfy-Org/Flux-1-Dev). The validator
prepares the checkpoint and copies the repository's
[FLUX.1 [dev] FP8 workflow](../../validate/etc/flux_dev_checkpoint_example_tiled_vae_mod.json)
into ComfyUI's workflows directory. To finish the check, launch ComfyUI in
the guest.

```bash
source "$HOME/deep_learn_pyenv/bin/activate"
cd "$HOME/local_comfyui_clone"
python3 main.py --disable-auto-launch --disable-xformers --disable-dynamic-vram
```

On your local computer, open another SSH connection and substitute your
existing VM login for `vm-user@vm-host`.

```bash
ssh -N -o ExitOnForwardFailure=yes -L 127.0.0.1:8188:127.0.0.1:8188 vm-user@vm-host
```

Open [http://127.0.0.1:8188](http://127.0.0.1:8188) locally, load
`flux_dev_checkpoint_example_tiled_vae_mod.json`, and queue it once. Confirm
that the queue finishes and produces an image. Stop ComfyUI and close the SSH
tunnel when finished.
