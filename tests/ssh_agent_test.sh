#!/usr/bin/env bash
# Sources .bashrc in a clean, non-interactive shell and checks SSH_AUTH_SOCK: a live agent
# the caller set is kept; on macOS, a missing or dead one becomes the agent launchd runs for
# this user, and elsewhere it is left alone.
#
#   tests/ssh_agent_test.sh

set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
. "$repo/tests/lib.sh"
work=$(mktemp -d)
agent_pid=
trap '[ -z "$agent_pid" ] || kill "$agent_pid" 2>/dev/null; rm -rf "$work"' EXIT

# Prints SSH_AUTH_SOCK after sourcing .bashrc with only HOME, PATH and the given variables
# set; stderr goes to $work/err. Non-interactive, as for `bash -lc` from an IDE or agent.
sock_after_bashrc() {
    env -i HOME="$work" PATH=/usr/bin:/bin "$@" \
        bash -c '. "$1"; printf %s "${SSH_AUTH_SOCK-}"' _ "$repo/.bashrc" 2> "$work/err"
}

# The agent launchd runs for this user, as .bashrc looks for it; empty when there is none
launchd_sock=
if [[ $OSTYPE == darwin* ]]; then
    for sock in /private/var/run/com.apple.launchd.*/Listeners /private/tmp/com.apple.launchd.*/Listeners; do
        if [ -S "$sock" ] && [ -O "$sock" ]; then
            launchd_sock=$sock
            break
        fi
    done
fi

# A live agent the caller set is kept, as one forwarded with ssh -A
eval "$(ssh-agent -a "$work/agent.sock" -s)" >/dev/null
agent_pid=$SSH_AGENT_PID
sock=$(sock_after_bashrc SSH_AUTH_SOCK="$work/agent.sock")
[ ! -s "$work/err" ] || fail "live agent: .bashrc wrote to stderr: $(cat "$work/err")"
expect_same "live agent set: SSH_AUTH_SOCK changed" "$work/agent.sock" "$sock"
kill "$agent_pid"
agent_pid=

# No agent, as over SSH without ssh -A, and a dead one, as from an SSH session that ended
for given in "" "SSH_AUTH_SOCK=$work/gone.sock"; do
    sock=$(sock_after_bashrc ${given:+"$given"})
    [ ! -s "$work/err" ] || fail "'$given': .bashrc wrote to stderr: $(cat "$work/err")"
    if [ -n "$launchd_sock" ]; then
        expect_same "'$given': not launchd's agent" "$launchd_sock" "$sock"
    elif [ -z "$given" ]; then
        expect_same "no agent, none from launchd: SSH_AUTH_SOCK set" "" "$sock"
    else
        expect_same "dead agent, none from launchd: SSH_AUTH_SOCK changed" "$work/gone.sock" "$sock"
    fi
done

if [ -z "$launchd_sock" ]; then
    echo "PASS: ssh agent (no launchd agent here: fallback not checked)"
else
    echo "PASS: ssh agent"
fi
