#!/usr/bin/env bash

source <(hermes completion bash)

#hermes() {
#  case "$PWD" in
#    "$HOME/Repos"/|"$HOME/tmp"/|"$HOME/Notes")
#      TERMINAL_DOCKER_MOUNT_CWD_TO_WORKSPACE=true ;;
#    *)
#      TERMINAL_DOCKER_MOUNT_CWD_TO_WORKSPACE=false ;;
#  esac
#  HERDR_ENV=1 HERDR_AGENT=hermes TERMINAL_DOCKER_MOUNT_CWD_TO_WORKSPACE="$TERMINAL_DOCKER_MOUNT_CWD_TO_WORKSPACE" command hermes "$@"
#}


hermes() {
  case "$PWD" in
    "$HOME/Repos"/*|"$HOME/tmp"/*|"$HOME/Notes"/*|"$HOME/.dotfiles")
      (cd "$PWD" && TERM_PROGRAM=ghostty HERDR_ENV=1 HERDR_AGENT=hermes command hermes --tui --in "$PWD" "$@") ;;
    *)
      (cd "$HOME/tmp/hermes" && TERM_PROGRAM=ghostty HERDR_ENV=1 HERDR_AGENT=hermes command hermes --tui "$@") ;;
  esac
}

hiris() {
  CODEX_HOME="$HOME/.codex-iris" hermes -p iris chat --in "$HOME/Repos/iris" "$@"
}

