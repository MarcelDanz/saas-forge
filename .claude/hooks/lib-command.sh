#!/bin/bash
# Library for the Bash hooks. Source it. It does not run alone.
# clean_command: print the command without heredoc bodies and without quoted text,
# so that a word inside a commit message or an echo never triggers a hook.
clean_command() {
  awk '{ i = index($0, "<<"); if (i) { print substr($0, 1, i - 1); exit } print }' <<< "$1" |
    perl -0pe 's/"(?:[^"\\]|\\.)*"//gs; s/\x27[^\x27]*\x27//gs'
}
# Start of a command segment: line start, or after ; & | ( or a newline.
SEG='(^|[;&|(]|'$'\n'')[[:space:]]*'
