
function glab_auth() {
    if ! command -v glab >/dev/null 2>&1; then
      echo "glab-auth: glab is not installed or not on PATH" >&2
      return 127
    fi

    glab auth login \
      --hostname gitlab.meteomatics.com \
      --ssh-hostname gitlab-ssh.meteomatics.com \
      --git-protocol ssh \
      --api-protocol https \
      --stdin
  }