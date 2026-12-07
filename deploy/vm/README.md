# DevHarness on a bare VM (no Docker)

Deploy DevHarness from the public repo (`https://github.com/desp2233/DevHarness`)
directly onto a Linux server, running on a uv-managed venv with the same
in-place self-restart ability as the `deploy/k8s` setup.

## Layout on the server

| Path | Purpose |
| --- | --- |
| `/opt/devharness/repo` | Git clone of the devharness repo. `git pull` + self-restart picks up new code. |
| `/opt/devharness/venv` | uv virtualenv (created with `uv venv --python 3.12`). |
| `/opt/devharness/data` | `DEVHARNESS_WORK_DIR`: logs, generated commands; `XDG_CONFIG_HOME` is `/opt/devharness/data/.config`, so `config.toml`, sessions, memory, and Telegram state live under `/opt/devharness/data/.config/devharness`. |
| `/opt/devharness/run` | Runtime control files only (supervisor PID + in-place restart marker). |
| `/etc/devharness/devharness.env` | Runtime configuration (chmod 600): LLM base URL, API key, model, optional Telegram settings. |
| `/usr/local/bin/devharness-vm-supervisor` | Supervisor loop (systemd `ExecStart`). |
| `/usr/local/bin/devharness-vm-restart` | In-place restart helper (`/vm:restart` or manual). |
| `/etc/systemd/system/devharness.service` | systemd unit; binds 127.0.0.1:8080. |

## Self-restart without stopping the service

Mirrors the K8s (`deploy/k8s`) and Docker (`deploy/docker`) designs:

```text
systemd (Restart=always)          <- only acts when the supervisor exits
└── devharness-vm-supervisor        <- bash loop, long-running
    └── devharness serve --telegram     <- the actual server, a CHILD process
```

- In-place restart (no systemd restart, code checkout/venv/state survive):
  - from inside the agent: `/vm:restart` (slash command installed by the
    supervisor on every start at `$DEVHARNESS_WORK_DIR/.devharness/commands/vm/restart.toml`)
  - from a shell: `devharness-vm-restart` (or `systemctl kill --signal=SIGUSR1 devharness.service`)
  - flow: marker file `/opt/devharness/run/restart-requested` is touched, the child
    gets SIGTERM, the supervisor sees the marker and immediately re-execs
    `devharness serve`. systemd never notices.
- Real crash (no marker): the supervisor exits with the child's status and
  systemd restarts the service (`Restart=always`).
- Upgrade flow: `cd /opt/devharness/repo && git pull && devharness-vm-restart` — the
  supervisor runs `uv pip install --no-editable '.[telegram]'` before
  every start, so the new code is installed into the venv automatically.

## Deploy (from your workstation)

`install-vm.sh` installs its sibling scripts and the systemd unit from its
own directory, so copy the whole `deploy/vm/` payload (not just the installer)
to the server.

```bash
# 1. Create the env file locally (never commit it)
cp deploy/vm/devharness.env.example deploy/vm/devharness.env
#    or reuse values from your deploy/k8s secret (same keys)
$EDITOR deploy/vm/devharness.env

# 2. Copy the deploy/vm payload + your env to the server
ssh root@<server> 'mkdir -p /tmp/devharness-vm'
scp deploy/vm/install-vm.sh \
    deploy/vm/devharness-vm-supervisor.sh \
    deploy/vm/devharness-vm-restart.sh \
    deploy/vm/devharness.service \
    deploy/vm/devharness.env \
    root@<server>:/tmp/devharness-vm/

# 3. Run the installer on the server (idempotent; re-run to update/redeploy)
ssh root@<server> 'bash /tmp/devharness-vm/install-vm.sh /tmp/devharness-vm/devharness.env && rm -rf /tmp/devharness-vm'

# 4. Verify
ssh root@<server> 'systemctl status devharness --no-pager; curl -fsS http://127.0.0.1:8080/api/v1/health'
```

`install-vm.sh` is idempotent; re-running it updates scripts/unit and redeploys.

## Day-2 operations

| Task | Command |
| --- | --- |
| Logs | `journalctl -u devharness -f` |
| In-place restart | `ssh root@<server> devharness-vm-restart` |
| Upgrade to latest main | `ssh root@<server> 'cd /opt/devharness/repo && git pull && devharness-vm-restart'` |
| Full service restart | `systemctl restart devharness` |
| Change config | edit `/etc/devharness/devharness.env`, then `systemctl restart devharness` (env is only read at process start) |
| Edit repo code manually | `cd /opt/devharness/repo` … then `devharness-vm-restart` |

## Notes / security

- All DevHarness state lives under `/opt/devharness` on the root ext4 filesystem
  and survives reboots: repo/venv, work dir + config (`/opt/devharness/data`),
  and the runtime control dir (`/opt/devharness/run`). Secrets are at
  `/etc/devharness/devharness.env`. Nothing is on tmpfs — `/run` is not used at
  all — so a reboot loses nothing.
- The server binds to `127.0.0.1` (override with `DEVHARNESS_VM_HOST` in
  `/etc/devharness/devharness.env`). DevHarness's HTTP API has no built-in auth in
  this configuration, so if you expose it publicly put an authenticating
  reverse proxy in front. Telegram uses outbound long polling — no inbound
  port is needed for the bot.
- `/etc/devharness/devharness.env` holds the API key and Telegram token: mode
  0600, never commit it to git.
- The venv pins Python 3.12 via `uv venv --python 3.12` (uv installs it on
  first use), matching the Docker images, instead of using the OS Python.
- Before switching the supervisor loop on, verify the unit logs show the
  server healthy for ~2 minutes (`journalctl -u devharness --since -2m`).
  Otherwise enable the safeguard `Environment=DEVHARNESS_VM_MIN_UPTIME=30` in
  the unit so a crash-looping child can't be hidden by the supervisor.
