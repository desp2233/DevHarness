#!/usr/bin/env bash
# devharness-vm-supervisor: run DevHarness as a supervised child so it can be
# restarted in place (same machine, same service, no systemd restart) — the
# same supervisor design as the deploy/k8s and deploy/docker setups.
#
# Restart triggers:
#   1. /usr/local/bin/devharness-vm-restart touches $MARKER and SIGTERMs the child.
#   2. SIGUSR1 to this process (e.g. systemctl kill --signal=SIGUSR1 devharness.service).
# When the child exits and $MARKER exists, the loop starts it again.
# When the child exits WITHOUT the marker (crash), the supervisor exits with
# the same status and systemd (Restart=always) takes over.
set -u

REPO_DIR="${DEVHARNESS_REPO_DIR:-/opt/devharness/repo}"
VENV_DIR="${DEVHARNESS_VENV_DIR:-/opt/devharness/venv}"
WORK_DIR="${DEVHARNESS_WORK_DIR:-/opt/devharness/data}"
RUNTIME_DIR="${DEVHARNESS_RUNTIME_DIR:-/opt/devharness/run}"
HOST="${DEVHARNESS_VM_HOST:-127.0.0.1}"
PORT="${DEVHARNESS_VM_PORT:-8080}"
MIN_UPTIME="${DEVHARNESS_VM_MIN_UPTIME:-0}"

MARKER="${RUNTIME_DIR}/restart-requested"
PID_FILE="${RUNTIME_DIR}/devharness.pid"
DEVHARNESS_BIN="${VENV_DIR}/bin/devharness"

mkdir -p "${RUNTIME_DIR}" "${WORK_DIR}"
export XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-${WORK_DIR}/.config}"

log() { echo "[devharness-vm] $*"; }

install_restart_command() {
    local commands_dir="${WORK_DIR}/.devharness/commands/vm"
    local command_file="${commands_dir}/restart.toml"
    mkdir -p "${commands_dir}"
    cat > "${command_file}" <<'EOF_COMMAND'
description = "Restart DevHarness in place on this VM"

prompt = """
Restart DevHarness on this VM so recent code changes take effect.

Use the bash tool to run:

DEVHARNESS_VM_RESTART_REASON="requested from /vm:restart" /usr/local/bin/devharness-vm-restart

After the command is scheduled, tell the user that DevHarness is restarting in place
on the same VM. The systemd service does not restart.

User note:
{{args}}
"""
EOF_COMMAND
}

sync_repo() {
    # Install/update the package from the repo checkout into the venv before
    # every (re)start, so `git pull` + in-place restart picks up new code.
    log "syncing devharness package from ${REPO_DIR}"
    (cd "${REPO_DIR}" && uv pip install --python "${VENV_DIR}/bin/python" --no-editable '.[telegram]')
}

child_pid=""
restart_pending=0

on_usr1() {
    restart_pending=1
    : > "${MARKER}"
    if [ -n "${child_pid}" ] && kill -0 "${child_pid}" 2>/dev/null; then
        kill -TERM "${child_pid}" 2>/dev/null
    fi
}

on_term() {
    rm -f "${MARKER}" "${PID_FILE}"
    if [ -n "${child_pid}" ] && kill -0 "${child_pid}" 2>/dev/null; then
        kill -TERM "${child_pid}" 2>/dev/null
        wait "${child_pid}" 2>/dev/null
    fi
    exit 143
}

trap on_usr1 USR1
trap on_term TERM INT

rm -f "${MARKER}" "${PID_FILE}"
install_restart_command

while true; do
    if ! sync_repo; then
        log "uv sync failed; retrying in 10s (service stays up)"
        sleep 10
        continue
    fi

    cmd=("${DEVHARNESS_BIN}" serve --host "${HOST}" --port "${PORT}" --work-dir "${WORK_DIR}")
    if [ -n "${DEVHARNESS_TELEGRAM_BOT_TOKEN:-}" ] && [ -n "${DEVHARNESS_TELEGRAM_ALLOWED_USERS:-}" ]; then
        cmd+=(--telegram)
    else
        log "Telegram disabled (missing DEVHARNESS_TELEGRAM_BOT_TOKEN or DEVHARNESS_TELEGRAM_ALLOWED_USERS)"
    fi

    log "starting DevHarness on ${HOST}:${PORT}"
    started_at=$(date +%s)
    "${cmd[@]}" &
    child_pid=$!
    printf '%s\n' "${child_pid}" > "${PID_FILE}"

    wait "${child_pid}"
    status=$?

    rm -f "${PID_FILE}"
    child_pid=""

    if [ -f "${MARKER}" ]; then
        rm -f "${MARKER}"
        log "restart requested; starting DevHarness again in place"
        restart_pending=0
        continue
    fi

    uptime=$(( $(date +%s) - started_at ))
    log "DevHarness exited with status ${status} after ${uptime}s (no restart requested)"

    if [ "${MIN_UPTIME}" != "0" ] && [ "${uptime}" -lt "${MIN_UPTIME}" ]; then
        log "uptime < DEVHARNESS_VM_MIN_UPTIME=${MIN_UPTIME}s; exiting so systemd reports the failure"
        exit "${status}"
    fi

    log "restarting child inside supervisor (crash loop guard disabled or uptime OK)"
    sleep 1
done
