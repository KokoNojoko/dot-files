#!/bin/bash
# Claude Code hook: tell me when Claude finishes, fails, or needs me.
#
# Always rings the terminal bell, so tmux marks the session's window with "!".
# Then it picks a banner by what you're looking at:
#   - another app in front (Safari...): a Ghostty notification. Clicking it brings
#     Ghostty forward, and AeroSpace switches to its workspace.
#   - Ghostty in front, but on another tmux window: a terminal-notifier banner.
#     Clicking it switches tmux to this session's window.
#   - Ghostty in front on this session's window: no banner, you can see it.
#
# Wired in ~/.claude/settings.json for Stop, StopFailure and Notification.
# Reads the hook's JSON on stdin and always exits 0, so it never blocks Claude.
#
# How it reaches Ghostty: hooks have no terminal of their own, so this looks up
# the terminal Claude runs in. Inside tmux, tmux would swallow the notification
# escape code, so it writes to the tmux client's terminal (the Ghostty one).

# Every run adds one line to this log, so you can see why a banner did or didn't show.
LOG="$HOME/.local/state/claude-notify.log"
log() {
    mkdir -p "${LOG%/*}"
    echo "$(date '+%Y-%m-%d %H:%M:%S') ${event:-?} pane=${TMUX_PANE:-none} front=${front_id:-?} tty=${client_tty:-none}: $1" >> "$LOG"
    (( $(wc -l < "$LOG") > 500 )) && tail -n 300 "$LOG" > "$LOG.tmp" && mv "$LOG.tmp" "$LOG"
}

input=$(cat)
field() { /usr/bin/jq -r "$1 // empty" <<< "$input" 2>/dev/null; }

event=$(field .hook_event_name)
cwd=$(field .cwd)
project=${cwd##*/}
[[ -z $cwd || $cwd == "$HOME" ]] && project="~"

# First meaningful line of a message, without markdown, at most 120 characters.
first_line() {
    grep -v '^[[:space:]]*$' | grep -v '^[[:space:]]*|' | head -1 |
        sed -E 's/^[[:space:]#>*-]+//; s/[*`]//g' | cut -c1-120
}

case $event in
    Stop)
        title="✅ Claude finished · $project"
        body=$(field .last_assistant_message | first_line)
        if [[ -z $body ]]; then
            transcript=$(field .transcript_path)
            [[ -f $transcript ]] && body=$(tail -n 300 "$transcript" |
                /usr/bin/jq -R 'fromjson?' 2>/dev/null |
                /usr/bin/jq -rs '[.[] | select(.type == "assistant") | .message.content[]? | select(.type == "text") | .text] | last // empty' 2>/dev/null |
                first_line)
        fi
        body=${body:-Done.} ;;
    StopFailure)
        title="❌ Claude stopped with an error · $project"
        body=$(field '.error.message // .error' | first_line)
        body=${body:-Check the terminal.} ;;
    Notification)
        type=$(field .notification_type)
        body=$(field .message | first_line)
        # "Waiting for your input" repeats the Stop notification a minute later.
        [[ $type == idle_prompt || $body == *"waiting for your input"* ]] && { log "skipped: idle reminder"; exit 0; }
        title="⏳ Claude needs you · $project"
        body=${body:-Check the terminal.} ;;
    *)
        log "skipped: unknown event"
        exit 0 ;;
esac

# Find the terminals: pane_tty gets the bell, client_tty gets the notification.
pane_tty="" client_tty=""
tmux_bin=$(command -v tmux || echo /opt/homebrew/bin/tmux)
if [[ -n ${TMUX:-} && -x $tmux_bin ]]; then
    pane_tty=$("$tmux_bin" display-message -p -t "${TMUX_PANE:-}" '#{pane_tty}' 2>/dev/null)
    client_tty=$("$tmux_bin" display-message -p -t "${TMUX_PANE:-}" '#{client_tty}' 2>/dev/null)
else
    p=$PPID
    while [[ ${p:-1} -gt 1 ]]; do
        t=$(ps -o tty= -p "$p" 2>/dev/null | tr -d ' ')
        if [[ -n $t && $t != "??" ]]; then client_tty=/dev/$t; break; fi
        p=$(ps -o ppid= -p "$p" 2>/dev/null | tr -d ' ')
    done
    pane_tty=$client_tty
fi

# The bell is cheap and harmless, so always ring it.
[[ -w $pane_tty ]] && printf '\a' > "$pane_tty"

# The notification escape code can't contain control characters, and ";" ends the title.
clean() { tr -d '\000-\037\177' <<< "$1"; }
title=$(clean "${title//;/,}")
body=$(clean "$body")
notifier=/opt/homebrew/bin/terminal-notifier

# NOTIFY_FRONT=<bundle id> fakes the front app, for testing.
front_id=${NOTIFY_FRONT:-$(lsappinfo info -only bundleid "$(lsappinfo front)" 2>/dev/null | sed -nE 's/.*bundleID="?([^"]*)"?.*/\1/p' | head -1)}
if [[ $front_id == com.mitchellh.ghostty && -z ${NOTIFY_FORCE:-} ]]; then
    # Is this session's window the one tmux is showing? Outside tmux, assume yes.
    shown="1 1"
    [[ -n $pane_tty && -n ${TMUX:-} ]] &&
        shown=$("$tmux_bin" display-message -p -t "$TMUX_PANE" '#{window_active} #{?session_attached,1,0}' 2>/dev/null)
    [[ $shown == "1 1" ]] && { log "skipped banner: Ghostty is showing this session"; exit 0; }

    if [[ -x $notifier ]]; then
        # Clicking runs tmux on this tmux server (its socket is the first field of $TMUX).
        socket=${TMUX%%,*}
        "$notifier" -title "$title" -message "$body" -group "claude-$TMUX_PANE" \
            -activate com.mitchellh.ghostty \
            -execute "'$tmux_bin' -S '$socket' select-window -t '$TMUX_PANE' \\; select-pane -t '$TMUX_PANE'" >/dev/null 2>&1
        log "sent terminal-notifier banner (Ghostty is on another tmux window): $title | $body"
    else
        log "no banner: Ghostty is on another tmux window and terminal-notifier is missing"
    fi
    exit 0
fi

if [[ -w $client_tty ]]; then
    printf '\033]777;notify;%s;%s\007' "$title" "$body" > "$client_tty" &&
        log "sent Ghostty banner: $title | $body"
elif [[ -x $notifier ]]; then
    # Not in a terminal Claude can reach (e.g. an IDE): use a plain macOS banner.
    "$notifier" -title "$title" -message "$body" \
        -activate com.mitchellh.ghostty -group "claude-$project" >/dev/null 2>&1
    log "sent terminal-notifier banner (no terminal found): $title"
else
    log "no banner: no terminal and no terminal-notifier"
fi
exit 0
