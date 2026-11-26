#!/bin/sh

set -eu

mode=${1:?missing mode}
socket=${2:?missing tmux socket path}
client=${3:-}
state_root=${XDG_STATE_HOME:-"$HOME/.local/state"}
state_dir="$state_root/tmux"
disabled_file="$state_dir/autolock.disabled"
legacy_state_file="$state_dir/autolock"

# Keep the timer on in tmux and let lock.sh make the shared decision.  This
# avoids per-session timeout settings drifting away from the user's toggle.
clear_session_timeouts() {
	tmux -S "$socket" set-option -g lock-after-time 300
	tmux -S "$socket" list-sessions -F '#{session_id}' | while IFS= read -r session; do
		tmux -S "$socket" set-option -u -t "$session" lock-after-time
	done
}

initialize_state() {
	mkdir -p "$state_dir"

	# Migrate the previous enabled/disabled state, then retain its default of
	# automatic locking being off for installations without a state file.
	if [ ! -e "$disabled_file" ] && [ -r "$legacy_state_file" ]; then
		legacy_state=
		IFS= read -r legacy_state < "$legacy_state_file" || true
		[ "$legacy_state" = enabled ] || : > "$disabled_file"
	elif [ ! -e "$disabled_file" ] && [ ! -e "$legacy_state_file" ]; then
		: > "$disabled_file"
	fi
}

is_enabled() {
	[ ! -e "$disabled_file" ]
}

case "$mode" in
	apply)
		initialize_state
		clear_session_timeouts
		;;
	toggle)
		initialize_state
		if is_enabled; then
			: > "$disabled_file"
			message="Automatic lock disabled"
		else
			rm -f "$disabled_file"
			message="Automatic lock enabled (5 minutes)"
		fi
		clear_session_timeouts
		[ -z "$client" ] || tmux -S "$socket" display-message -c "$client" "$message"
		;;
	*)
		printf 'Unknown automatic-lock mode: %s\n' "$mode" >&2
		exit 2
		;;
esac
