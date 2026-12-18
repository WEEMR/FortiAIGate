#!/usr/bin/env bash
# FortiAIGate 8.0.2 build0055. Run as the Deployment Assistant operator.
set +x
set -euo pipefail
umask 077
export LC_ALL=C
unset SSLKEYLOGFILE
die() { printf 'STOP: %s\n' "$1" >&2; exit 2; }
trap 'die "The release check could not finish."' ERR
root=/opt/fortiaigate
prefix=FortiAIGate_8.0.2_GPU
url='https://raw.githubusercontent.com/WEEMR/FortiAIGate/gpu-files-2026-12-17.1/scripts/AWS/GPU/files/releases/2026-12-17.1/FortiAIGate_GPU_Files.sh'
count=0
while read -r path md sha; do
  paths[count]=$path; md5[count]=$md; sha512[count]=$sha
  count=$((count+1))
done <<'FILES'
Images/FAIG_api-V8.0.2-build0055-FORTINET.tar b3fdab5e2c6e0db095949815cc4305d0 4ea06391487cc7be6cd78b33673e9f4d050bdfca21e9913cdb400a346df0939da79611f1f63cf61ea2c613d75555414e08801aa24c337eff5c15e36ff1953741
Images/FAIG_webui-V8.0.2-build0055-FORTINET.tar a3eba648981cab1aa97d1c28b2245d92 bd95915983e168d49fe1bb5aa84e186390bcfa342aa575d1d52c600c7e46c8331fae842383a5d2b4da3fd33f11700a9f2bcafab64fceb98ff0adda6e8bbe3ee6
Images/FAIG_llm-gateway-V8.0.2-build0055-FORTINET.tar dc9cdd94ac784ce0bd781ee327807bae 2cd8a25fd5f11336d06da56a436ba26adfd5e95c85338ae14e7836c9ddb39b23ff70e00ee91bd50dabfa4fb88df56f7b9e92c722649bc46ae0b873fdaeec1b2e
Images/FAIG_logd-V8.0.2-build0055-FORTINET.tar 960737cb329306981692169e7c8a69d1 03cad6ca1d698d5d60831ecdd32030100bb46667e4a3c72a48a4f58b873747109598f606aa169f212de3446019515fb1734529e35baa8e9f64d4304a4ac6b881
Images/FAIG_license_manager-V8.0.2-build0055-FORTINET.tar 3305153349f5f6a8df18e634184bc9cc 152d6f2f2041e351a564c996dcb189370da923003c745be360a89fd5779c7c869a7fe41493f29d5ae6073ebc6d2700e0346b2ae7823e36e320e00917519502b8
Images/FAIG_guardrail-V8.0.2-build0055-FORTINET.tar fce13c486ed8c8560a6358c5d8006dc3 9f94afc10b270e1e87384590d99dfe339b6a2010071f397b3e076e975209454d74fe7d1b2d886c89d163fe84a896b4904168efb745d11f65b571d75a05174ca4
Images/FAIG_guardrail-scanner-V8.0.2-build0055-FORTINET.tar 3b00291082b338a5f44b506d78b56f1d 770ac73211493989780bb9dd533056fa25455f6030555cfd2b8240c56a076403497b61b571fed9cbb314a429fff56774dca0de808bd00f390a209727cc0f6910
Images/FAIG_custom-triton-V8.0.2-build0055-FORTINET.tar 534a9dad37e777aac378a3844851e38a 43357a4e8c4b6d2030821575b8367c0a4b3eb6bc1d0bbfe2dda2344a3ea2dd0b08e256be5578b4ecb895db89acc0e6510c51ba2cad22d4f6e828b094723bd920
Images/FAIG_faig-models-V8.0.2-build0055-FORTINET.tar f4fc940dc03237c24bf15e1aa53e594f 980b116ac87592538305e0039d3e5fa2c5d955d375f0dbe9ffd256f247664347bd7275b88863b2a7df5b8030bd334aa7e22b0f1363cef77712358c5e5fe229e8
Images/FAIG_vllm-server-V8.0.2-build0055-FORTINET.tar b1b485ee61db72779a0a61fda7e6636b f5531801a06d228bab9552b40c013fe137da97893ba85530a46a1285dd7c727e5a3d4fa2827c8b890b6f0c9618acea6016ba1a8c299d295364385133466a4680
Installer/FAIG_deploy-docker-compose-cli-V8.0.2-build0055-FORTINET.tar.gz 0e0a8e5729812b84c0bcaff7e3f2797b 50d252e90d496ef1b8460802504112bd8ebfe02de2633674f723a46469924d729772fac176c2511f8f9c420e1826cc6bbd0632eb18771fc20dc6ce30133b11c3
FILES
[[ $count == 11 ]] || die "Incomplete build0055 reference."

# Only the operator in CloudShell signs. Do not log or redirect this output.
issue() {
  local bucket=$1 ttl=$2 path bytes link encoded pin index=0
  [[ -t 1 ]] || die "Use an interactive CloudShell terminal. Never redirect temporary access."
  [[ $bucket =~ ^[a-z0-9][a-z0-9-]{1,61}[a-z0-9]$ ]] || die "Specify a valid us-east-1 release bucket."
  [[ $ttl =~ ^[1-9][0-9]{0,4}$ ]] && (( ttl <= 43200 )) || die "Expiry must be 1 to 43200 seconds."
  command -v aws >/dev/null || die "Generate access in AWS CloudShell."
  export AWS_PAGER='' AWS_CLI_AUTO_PROMPT=off
  pin=$(sha256sum < "$0"); pin=${pin%% *}
  local bundle=''
  for path in "${paths[@]}"; do
    index=$((index+1))
    printf '\rPreparing temporary access  %2d / 11' "$index" >&2
    bytes=$(aws s3api head-object --region us-east-1 --bucket "$bucket" --key "$prefix/$path" \
      --query ContentLength --output text 2>/dev/null) || die "Missing or inaccessible: $path"
    [[ $bytes =~ ^[1-9][0-9]{0,11}$ ]] || die "Invalid size for $path"
    link=$(aws s3 presign "s3://$bucket/$prefix/$path" --region us-east-1 --expires-in "$ttl" 2>/dev/null) ||
      die "Could not sign $path"
    validate_link "$path" "$link"
    bundle+="$bytes $link"$'\n'
  done
  encoded=$(printf '%s' "$bundle" | base64 | tr -d '\r\n')
  printf '\nPRIVATE. Access lasts up to %s seconds or until the AWS session expires.\n' "$ttl" >&2
  printf 'Use only on an authorized host. Do not save, log, or share this block.\n' >&2
  printf 'In Linux Bash first run set +o history on its own line. Paste the entire block, then run set -o history.\n\n' >&2
  # The script itself is public. The encoded handoff is a bearer secret.
  printf '%s\n' '(' '  set +x' '  set -euo pipefail' '  umask 077' '  trap '\''printf "STOP: Could not fetch or verify the helper.\\n" >&2; exit 2'\'' ERR' '  f=$(mktemp)' '  trap '\''rm -f -- "$f"'\'' EXIT'
  printf "  curl -q --fail --location --silent --show-error --retry 3 --proto '=https' '%s' -o \"\$f\"\n" "$url"
  printf "  printf '%%s  %%s\\\\n' '%s' \"\$f\" | sha256sum -c - >/dev/null\n" "$pin"
  printf '%s\n' '  trap - ERR'
  printf "  printf '%%s' '"
  printf '%s' "$encoded" | fold -w 72
  printf "' | bash \"\$f\" --receive\n)\n"
}

validate_link() {
  local path=$1 link=$2 base query
  base=${link%%\?*}; query=${link#*\?}
  [[ $base =~ ^https://([a-z0-9-]+\.)?s3(\.us-east-1)?\.amazonaws\.com/([a-z0-9-]+/)?FortiAIGate_8\.0\.2_GPU/ &&
     $base == */"$prefix/$path" && $query == *X-Amz-Signature=* &&
     $link =~ ^[-a-zA-Z0-9.:/%_?=~+\&]+$ ]] || die "Invalid S3 access for $path."
}

mode=${1:-}
case $mode in
  --presign)
    (( $# == 2 || $# == 3 )) || die "Use --presign BUCKET [SECONDS]."
    issue "$2" "${3:-3600}"
    exit 0 ;;
  --verify-only)
    (( $# <= 2 )) || die "Use --verify-only [DIR]."
    root=${2:-$root}; [[ $root == /* ]] || root=$PWD/$root ;;
  --receive)
    [[ $# == 1 && ! -t 0 ]] || die "Use the private block generated in CloudShell."
    bundle=$(base64 -d 2>/dev/null) || die "Incomplete transfer code. Copy the full block."
    i=0
    while read -r bytes link; do
      [[ $i -lt $count && $bytes =~ ^[1-9][0-9]{0,11}$ ]] || die "Invalid transfer code."
      validate_link "${paths[i]}" "$link"
      links[i]=$link; sizes[i]=$bytes
      i=$((i+1))
    done < <(printf '%s\n' "$bundle")
    unset bundle link
    (( i == count )) || die "Incomplete transfer code."
    [[ $EUID != 0 ]] || die "Run as the Deployment Assistant operator, without sudo."
    command -v curl >/dev/null || die "Install curl first."
    [[ ! -L "$root" ]] || die "Refusing a linked destination."
    for folder in "$root/Images" "$root/Installer"; do
      [[ ! -L "$folder" ]] || die "Refusing a linked archive directory."
      if [[ ! -d "$folder" ]]; then
        sudo install -d -m 0750 -o "$(id -un)" -g "$(id -gn)" -- "$folder" ||
          die "Could not create the destination directory."
      fi
      [[ -O "$folder" && -w "$folder" ]] || die "Run as the owner of $folder."
    done ;;
  *) die "Use --verify-only [DIR] or --presign BUCKET [SECONDS] in CloudShell." ;;
esac

work=$(mktemp -d)
worker=''
trap 'if [[ -n $worker ]]; then kill "$worker" 2>/dev/null || :; fi; rm -rf -- "$work"' EXIT
trap 'die "Interrupted. Rerun to resume incomplete downloads."' INT TERM HUP
for tool in md5sum sha512sum mkfifo tee stat; do
  command -v "$tool" >/dev/null || die "Missing $tool. Install coreutils."
done
mkfifo "$work/left" "$work/right"
start=$SECONDS; total=0; ok=0; result=0
tty=0; green=''; red=''; cyan=''; reset=''; good=OK; bad=FAIL; dot='|'; bar='='
if [[ -t 1 && ${TERM:-xterm} != dumb ]]; then
  tty=1
  if [[ -z ${NO_COLOR+x} ]]; then
    green=$'\033[32m'; red=$'\033[31m'; cyan=$'\033[36m'; reset=$'\033[0m'
    good='✓'; bad='✗'; dot='·'; bar='█'
  fi
fi
human() {
  local n=$1 unit=B div=1
  if (( n >= 1073741824 )); then unit=GiB; div=1073741824
  elif (( n >= 1048576 )); then unit=MiB; div=1048576
  elif (( n >= 1024 )); then unit=KiB; div=1024
  else printf '%d B' "$n"; return; fi
  printf '%d.%d %s' "$((n/div))" "$((n%div*10/div))" "$unit"
}
size() { stat -c %s -- "$1" 2>/dev/null || stat -f %z "$1" 2>/dev/null; }
progress() {
  (( tty )) || return 0
  local n=$2 max=$3 phase=$1 elapsed=$((SECONDS-$4)) pos cells='' pct
  (( elapsed > 0 )) || elapsed=1
  pct=$((100*n/max)); if (( pct > 100 )); then pct=100; fi
  for ((pos=0;pos<12;pos++)); do
    if (( pos*100 < pct*12 )); then cells+=$bar; else cells+='-'; fi
  done
  printf '\r%-16.16s %s %s%s%s %3d%%  %s/%s  %s/s    ' "$short" "$phase" "$cyan" "$cells" "$reset" "$pct" "$(human "$n")" "$(human "$max")" "$(human "$(((n-${5:-0})/elapsed))")"
}
clear_progress() { if ((tty)); then
  if [[ -n $cyan ]]; then printf '\r\033[K'; else printf '\r%76s\r' ''; fi
fi; }

# One read of the archive. Only the two small result lines live in the private work area.
check() {
  local file=$1 bytes=$2 a b now rc=0 label n before=$SECONDS
  exec 9<"$file" || return 2
  md5sum <"$work/left" >"$work/md5" & a=$!
  sha512sum <"$work/right" >"$work/sha" & b=$!
  tee "$work/left" <&9 >"$work/right" & worker=$!
  exec 9<&-
  if ((tty)); then
    progress Hash 0 "$bytes" "$before"
    while kill -0 "$worker" 2>/dev/null; do
      now=0
      if [[ -r /proc/$worker/fdinfo/0 ]]; then
        while read -r label n; do
          if [[ $label == pos: && $n =~ ^[0-9]+$ ]]; then now=$n; break; fi
        done 2>/dev/null <"/proc/$worker/fdinfo/0" || :
      fi
      progress Hash "$now" "$bytes" "$before"
      sleep 0.3
    done
    clear_progress
  fi
  wait "$worker" || rc=2; worker=''
  wait "$a" || rc=2; wait "$b" || rc=2
  ((rc == 0)) || return 2
  read -r actual_m _ <"$work/md5" || return 2
  read -r actual_s _ <"$work/sha" || return 2
  [[ $actual_m == "${md5[i]}" && $actual_s == "${sha512[i]}" ]] || return 1
}

fetch() {
  local dest=$1 expected=$2 before=$SECONDS now=0 initial=0
  if [[ -f "$dest" ]]; then initial=$(size "$dest") || return 2; fi
  # Disable .curlrc. Keep the signed query out of argv, files, traces and diagnostics.
  curl -q --silent --show-error --fail --location --proto '=https' --proto-redir '=https' \
    --max-redirs 0 --connect-timeout 20 --speed-limit 1024 --speed-time 90 \
    --retry 3 -C - --output "$dest" --config - \
    < <(printf 'url = "%s"\n' "${links[i]}") 2>/dev/null & worker=$!
  if ((tty)); then
    while kill -0 "$worker" 2>/dev/null; do
      now=$(size "$dest") || now=0
      progress Get "$now" "$expected" "$before" "$initial"
      sleep 0.4
    done
    clear_progress
  fi
  local rc=0
  wait "$worker" || rc=2; worker=''
  ((rc == 0)) && [[ $(size "$dest") == "$expected" ]] || return 2
}

# Keep valid completed files, resume a .part and promote only fully verified bytes.
process_file() {
  local dest=$1 part=$1.part expected rc=0
  reason='missing or unsafe file'; bytes=0
  [[ ! -L "$root" && ! -L "${dest%/*}" && ! -L "$dest" ]] || return 2
  if [[ $dest == *.tar && ( -e $dest.gz || -L $dest.gz ) ]]; then
    reason='use the original .tar only'; return 2
  fi
  if [[ -e "$dest" ]]; then
    [[ -f "$dest" && -s "$dest" && -r "$dest" ]] || return 2
    bytes=$(size "$dest") || return 2
    reason='read failed'
    check "$dest" "$bytes" || rc=$?
    return "$rc"
  fi
  [[ $mode == --receive ]] || return 2
  expected=${sizes[i]}
  reason='unsafe or oversize partial file'
  [[ ! -L $part ]] || return 2
  if [[ -e $part ]]; then
    [[ -f $part && -O $part && $(stat -c %h -- "$part" 2>/dev/null || stat -f %l "$part") == 1 ]] || return 2
    bytes=$(size "$part") || return 2
    ((bytes <= expected)) || return 2
  fi
  if ((bytes < expected)); then
    reason='download failed, refresh access and retry'
    fetch "$part" "$expected" || return 2
  fi
  bytes=$expected; reason='read failed'
  check "$part" "$bytes" || rc=$?
  if ((rc == 1)); then
    # A mismatched partial cannot resume from EOF. Discard only our failed staging file.
    rm -f -- "$part" || return 2
  elif ((rc == 0)); then
    reason='cannot finalize verified archive'
    mv -n -- "$part" "$dest" && [[ ! -e $part ]] || return 2
  fi
  return "$rc"
}

difference() {
  printf '    %-7s expected %.8s...%s  actual %.8s...%s\n' "$1" "$2" "${2: -8}" "$3" "${3: -8}"
}
rule='------------------------------------------------------------------------'
printf '\n%sFortiAIGate 8.0.2 build0055 %s release check%s\n%s\n' "$cyan" "$dot" "$reset" "$rule"
for ((i=0;i<count;i++)); do
  path=${paths[i]}; name=${path#*/}; short=${name%-V8*}
  rc=0; actual_m=''; actual_s=''
  process_file "$root/$path" || rc=$?
  if ((rc == 2)); then
    printf '  %s%s%s  %s  %s\n' "$red" "$bad" "$reset" "$name" "$reason"
    result=2
    continue
  fi
  m=$good; s=$good; status=$good; color=$green
  if ((rc == 0)); then
    ok=$((ok+1)); total=$((total+bytes))
  else
    status=$bad; color=$red
    if ((result == 0)); then result=1; fi
    [[ $actual_m == "${md5[i]}" ]] || m=$bad
    [[ $actual_s == "${sha512[i]}" ]] || s=$bad
  fi
  printf '  %s%s%s  %-31s %10s   MD5 %s  SHA-512 %s\n' "$color" "$status" "$reset" "$short${name#*-FORTINET}" "$(human "$bytes")" "$m" "$s"
  if [[ $m == "$bad" ]]; then difference MD5 "${md5[i]}" "$actual_m"; fi
  if [[ $s == "$bad" ]]; then difference SHA-512 "${sha512[i]}" "$actual_s"; fi
done
elapsed=$((SECONDS-start))
printf '%s\n  %d of %d verified %s %s %s %dm %02ds\n' "$rule" "$ok" "$count" "$dot" "$(human "$total")" "$dot" "$((elapsed/60))" "$((elapsed%60))"
if ((result)); then
  printf 'STOP: Review failed files. Do not import or install this release.\n' >&2
fi
exit "$result"
