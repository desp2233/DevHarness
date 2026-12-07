#!/usr/bin/env sh
# devharness-docker-supervisor: run DevHarness as a supervised child so it can be
# restarted in place WITHOUT the container exiting — the same supervisor
# design as deploy/vm and deploy/k8s.
#
# Restart trigger: /usr/local/bin/restart-devharness (also invoked by the agent
# through the /docker:restart slash command) touches $MARKER and SIGTERMs the
# child. When the child exits and $MARKER exists, the loop starts it again.
# When the child exits WITHOUT the marker (crash), the supervisor exits with
# the same status and Docker's restart policy (e.g. `unless-stopped`) takes
# over.
set -eu

WORK_DIR="${DEVHARNESS_WORK_DIR:-/workspace}"
MARKER="${DEVHARNESS_DOCKER_RESTART_MARKER:-/tmp/devharness-restart-requested}"
PID_FILE="${DEVHARNESS_DOCKER_PID_FILE:-/tmp/devharness-server.pid}"
HOST="${DEVHARNESS_HOST:-127.0.0.1}"
PORT="${DEVHARNESS_PORT:-8080}"

install_restart_command() {
    if [ "${DEVHARNESS_DOCKER_INSTALL_RESTART_COMMAND:-1}" = "0" ]; then
        return 0
    fi
    commands_dir="${WORK_DIR}/.devharness/commands/docker"
    command_file="${commands_dir}/restart.toml"
    mkdir -p "${commands_dir}"
    if [ -f "${command_file}" ]; then
        echo "[devharness-docker] keeping existing restart command at ${command_file}"
        return 0
    fi
    cat > "${command_file}" <<'EOF_COMMAND'
description = "Restart DevHarness inside the current Docker container"

prompt = """
Restart DevHarness in this Docker container so recent changes take effect.

Use the bash tool to run:

DEVHARNESS_DOCKER_RESTART_REASON="requested from /docker:restart" /usr/local/bin/restart-devharness

After the command is scheduled, tell the user that DevHarness is restarting in the
same container. Do not stop or recreate the container; it keeps running.

User note:
{{args}}
"""
EOF_COMMAND
    echo "[devharness-docker] installed restart command at ${command_file}"
}

child_pid=""
terminate_child() {
    if [ -n "${child_pid}" ] && kill -0 "${child_pid}" 2>/dev/null; then
        kill -TERM "${child_pid}" 2>/dev/null || true
        wait "${child_pid}" 2>/dev/null || true
    fi
    rm -f "${PID_FILE}"
    exit 143
}

trap terminate_child TERM INT
rm -f "${MARKER}" "${PID_FILE}"
install_restart_command

while true; do
    set -- serve --host "${HOST}" --port "${PORT}" --work-dir "${WORK_DIR}"
    if [ -n "${DEVHARNESS_TELEGRAM_BOT_TOKEN:-}" ] && [ -n "${DEVHARNESS_TELEGRAM_ALLOWED_USERS:-}" ]; then
        set -- "$@" --telegram
    else
        echo "[devharness-docker] Telegram disabled (missing DEVHARNESS_TELEGRAM_BOT_TOKEN or DEVHARNESS_TELEGRAM_ALLOWED_USERS)"
    fi

    echo "[devharness-docker] starting DevHarness on ${HOST}:${PORT}"
    devharness "$@" &
    child_pid=$!
    printf '%s\n' "${child_pid}" > "${PID_FILE}"

    set +e
    wait "${child_pid}"
    status=$?
    set -e

    rm -f "${PID_FILE}"
    child_pid=""

    if [ -f "${MARKER}" ]; then
        rm -f "${MARKER}"
        echo "[devharness-docker] restart requested; starting DevHarness again (container stays up)"
        continue
    fi

    echo "[devharness-docker] DevHarness exited with status ${status} and no restart was requested"
    echo "[devharness-docker] letting the container exit so Docker restarts it"
    exit "${status}"
done
