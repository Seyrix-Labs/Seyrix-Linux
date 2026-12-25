#!/usr/bin/env bash
# Sourced by the disposable guest's interactive test terminals.
__seyrix_harness_prompt() {
  printf '%s\n' "$PWD" > "/tmp/seyrix-prompt-$BASHPID"
}
PROMPT_COMMAND+=(__seyrix_harness_prompt)
__seyrix_harness_line() {
  { printf '%s\n' "$BASHPID"; printf '%s' "$READLINE_LINE"; } > /tmp/seyrix-readline
}
bind -x '"\C-g":__seyrix_harness_line'
