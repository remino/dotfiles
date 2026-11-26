#!/bin/sh

# tmux executes lock-command from its server environment, so consult a file in
# the user's state directory rather than a per-server tmux option.  The toggle
# manages this marker, making its decision consistent across tmux servers.
state_root=${XDG_STATE_HOME:-"$HOME/.local/state"}
disabled_file="$state_root/tmux/autolock.disabled"

[ ! -e "$disabled_file" ] || exit 0

# Set TMUX_LOCK_COMMAND to use a different locker.  It may be either an
# executable name/path or a complete shell command (for example,
# "loginctl lock-session").
lock_command=${TMUX_LOCK_COMMAND:-vlock}

[ -n "$lock_command" ] || exit 0
lock_program=${lock_command%% *}
command -v "$lock_program" >/dev/null 2>&1 || exit 0

exec sh -c "$lock_command"
