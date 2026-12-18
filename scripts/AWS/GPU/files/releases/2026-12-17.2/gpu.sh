#!/usr/bin/env bash
# Parse the complete block before doing any work when piped from curl.
(
  set +x
  set -euo pipefail
  umask 077
  unset SSLKEYLOGFILE
  case "$#:${1-}" in
    0:|1:verify) set -- --verify-only ;;
    2:sign) set -- --presign "$2" ;;
    *) echo 'Usage: gpu.sh [verify | sign BUCKET]' >&2; exit 2 ;;
  esac
  trap 'echo "STOP: Could not fetch or verify the GPU helper." >&2; exit 2' ERR
  helper=$(mktemp)
  trap 'rm -f -- "$helper"' EXIT
  curl -qfsSL --retry 3 --proto '=https' --proto-redir '=https' \
    --connect-timeout 15 --max-time 120 --max-filesize 1048576 'https://raw.githubusercontent.com/WEEMR/FortiAIGate/gpu-files-2026-12-17.2/scripts/AWS/GPU/files/releases/2026-12-17.2/FortiAIGate_GPU_Files.sh' -o "$helper"
  printf '%s  %s\n' 'c252b35f838a8214ef2bdccd80ad4a923a577e0dc277bbad0c6fb7dec18a93ed' "$helper" | sha256sum -c - >/dev/null
  trap - ERR
  bash "$helper" "$@" </dev/null
)
