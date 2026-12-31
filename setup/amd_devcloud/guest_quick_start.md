# AMD DevCloud MI300X guest quick start

Start after the [first root SSH login](README.md#create-the-droplet-manually)
on a fresh experimental single-GPU Ubuntu 24.04 Bare OS Droplet. Keep the
root session open until a separate SSH login passes preflight. The examples
use `rocmuser` as the new guest username. Keep the provider API context and
private SSH key on your control computer.

Billing continues through reboots and power-off. Set a time budget and keep
the [manual destruction instructions](README.md#destroy-the-droplet-manually)
available even if setup fails.

## Verify the provisioned SSH key

**Control computer.** The [create command](README.md#create-the-droplet-manually)
passes the selected key ID through `--ssh-keys`. [DigitalOcean seeds the
public key into root's authorized keys at creation](https://docs.digitalocean.com/reference/api/reference/ssh-keys/).
Use the matching public key file on your control computer to get its fingerprint.

```bash
ssh-keygen -lf "${ssh_private_key_file}.pub"
```

**Root SSH session.** Verify the fingerprint against the guest file and
inspect the entries for additional keys or restrictions.

```bash
ssh-keygen -lf /root/.ssh/authorized_keys
less /root/.ssh/authorized_keys
```

Proceed only if the file contains the single ordinary public key you chose
for this account and its fingerprint matches. If the file is missing, empty,
restricted, or contains unexpected entries, keep the root session open and
investigate the provisioning and SSH configuration. The bootstrap copies the
**entire input file** to `/home/rocmuser/.ssh/authorized_keys`. Every key that
grants access to `rocmuser` also grants **full passwordless sudo**.

## Check out the reviewed revision and create rocmuser

**Control computer.** Choose a reviewed commit available in the public
repository. Record its full ID from a trusted local checkout. For example,
if you have reviewed the current checkout:

```bash
git rev-parse --verify 'HEAD^{commit}'
```

**Root SSH session.** Run the following block here and again as `rocmuser`
below. Use the same full commit ID both times. Each account needs Git and a
fresh checkout under its own home. The public HTTPS clone needs no GitHub
credentials. GitHub checks write permission separately on push. Keep tokens
and SSH agent forwarding off the guest.

```bash
reviewed_commit='<REVIEWED_FULL_COMMIT_ID>'
git -c http.followRedirects=false clone --no-checkout -- \
    https://github.com/tedliosu/cloud_rocm_env_setup.git "$HOME/cloud_rocm_env_setup" &&
    cd "$HOME/cloud_rocm_env_setup" &&
    test "$(git rev-parse --verify "$reviewed_commit^{commit}")" = "$reviewed_commit" &&
    git checkout --detach "$reviewed_commit"
```

Stop if the clone or revision check fails. From the reviewed root checkout,
preview the handoff. Plan mode describes the checks and skips live inspection.
It creates a password-disabled user with `adm`, `video`, and `render` group
membership and the sudo policy described above. Root's SSH file stays in place.

```bash
./setup/amd_devcloud/bin/amd_devcloud_root_bootstrap.sh \
    --target-user rocmuser --authorized-key-file /root/.ssh/authorized_keys --show-plan-only
```

After reviewing the plan and confirming the key, run the bootstrap.

```bash
./setup/amd_devcloud/bin/amd_devcloud_root_bootstrap.sh \
    --target-user rocmuser --authorized-key-file /root/.ssh/authorized_keys
```

**Control computer, second terminal.** Set `droplet_ipv4` and
`ssh_private_key_file` as in the provisioning guide. Open a separate SSH
connection with that key while keeping the root session available.

```bash
ssh -a -o ControlPath=none -o IdentitiesOnly=yes -o PreferredAuthentications=publickey \
    -i "$ssh_private_key_file" \
    "rocmuser@$droplet_ipv4"
```

**Ordinary-user SSH session.** Repeat the direct clone and checkout block
as `rocmuser`, then run the read-only handoff check from the checkout root.

```bash
./setup/amd_devcloud/bin/amd_devcloud_handoff_preflight.sh
```

Confirm that preflight passes for `rocmuser` and `/home/rocmuser` before
closing the root session. It checks the effective groups, repository access,
and sudo policy. Run all remaining guest commands as `rocmuser`.

## Run setup across two reboots

Choose one setup command and keep the same options across reruns. The
default builds the common minimum baseline. The optional packaged AMD
RAPIDS environment adds the reviewed AMD CuPy and hipCIM wheels and their
workload checks. Preview your choice with `--show-plan-only`. A preview skips
live admission checks and system changes. Stop if admission rejects the
image or existing GPU stack. Review any UFW warning before relying on the
guest firewall. The default validator requires the project's UFW baseline.

**Baseline**

```bash
cd "$HOME/cloud_rocm_env_setup"
./setup/amd_devcloud/bin/amd_devcloud_env_setup.sh --show-plan-only
./setup/amd_devcloud/bin/amd_devcloud_env_setup.sh
```

**Baseline plus packaged AMD RAPIDS**

```bash
cd "$HOME/cloud_rocm_env_setup"
./setup/amd_devcloud/bin/amd_devcloud_env_setup.sh --packaged-amd-rapids-env-setup --show-plan-only
./setup/amd_devcloud/bin/amd_devcloud_env_setup.sh --packaged-amd-rapids-env-setup
```

1. Setup checks the handoff and bare OS state, inspects UFW, upgrades system
   packages, installs tmux, and requests the **system-upgrade reboot**.
2. After the **system-upgrade reboot**, reconnect as `rocmuser`. Start tmux
   using the block below and rerun the live command inside it. Setup verifies
   the running kernel security floor, installs and holds the repository
   bootstrap package, installs the AMDGPU driver, and requests the **driver
   reboot**.
3. After the **driver reboot**, reconnect as `rocmuser` and use the same tmux
   block again. Rerun the live command inside tmux. Setup checks the driver,
   devices, and native `gfx942` MI300X identity, then installs versioned
   ROCm 7.2.3 and the requested environments.

Run this on the guest after **each** reboot. A new tmux session starts in
the ordinary user's checkout.

```bash
tmux new-session -A -s rocm-setup -c "$HOME/cloud_rocm_env_setup"
```

A reboot ends both SSH and tmux. If only SSH drops, reconnect and use the
same tmux command to reattach. Check for a running setup before rerunning it.
Setup requires a changed boot ID to acknowledge each reboot. If a stage
fails or the driver and milestones disagree, preserve the error and inspect
the reported state.
Keep the checkout and its `setup/amd_devcloud/state_trackers/` intact.

## Validate from a fresh login

After setup finishes, open a new ordinary-user SSH login so the managed
`~/.profile` block takes effect. Check that `hipconfig` comes from
`/opt/rocm-7.2.3/bin` and that the reported root resolves to
`/opt/rocm-7.2.3`. Leave `HSA_OVERRIDE_GFX_VERSION` unset and keep library
paths scoped to the commands that need them.

```bash
cd "$HOME/cloud_rocm_env_setup"
command -v hipconfig
realpath -- "$(hipconfig --rocmpath)"
```

Run the main validator for the baseline. It checks the firewall and ROCm,
then exercises HIP, hipCollections, PyTorch, and Triton. It also checks
present optional environments.

```bash
./validate/bin/validate_main.sh
```

If you requested packaged AMD RAPIDS, use this command **instead** to run
the baseline and require the complete packaged environment.

```bash
./validate/bin/validate_main.sh --fail-on-no-packaged-amd-rapids-env
```

Run the separate read-only probe for a dated environment report. Choose
terminal output or the file capture below.

```bash
./setup/amd_devcloud/bin/amd_devcloud_acceptance_probe.sh
```

To save a copy, redirect the probe's output to a fresh file on the guest.
After the probe succeeds, retrieve the file with `rsync` installed on both
ends.

**Guest, checkout root**

```bash
./setup/amd_devcloud/bin/amd_devcloud_acceptance_probe.sh > "$HOME/devcloud-acceptance.txt"
```

**Control computer, in a private results directory outside the checkout**

```bash
rsync -e "ssh -a -o IdentitiesOnly=yes -i '$ssh_private_key_file'" \
    "rocmuser@$droplet_ipv4:devcloud-acceptance.txt" ./
```

Verify the retrieved report and save any needed workload results and logs
before deleting the VM. Check the copies for secrets before sharing. Return
to the provisioning guide to [destroy the Droplet manually](README.md#destroy-the-droplet-manually)
and confirm the exact ID is gone.
