#!/bin/bash
# Build one Northwater image and request it the way OpenShift will:
# an arbitrary uid in group 0, a read-only root, and a writable data directory.
set -euo pipefail

kind=${1:?usage: verify-image.sh python|java}
root=$(cd "$(dirname "$0")/.." && pwd)
runtime=${CONTAINER_RUNTIME:-docker}

case "$kind" in
  python)
    context="$root/northwater"
    image=northwater-python:ci
    data_mount=/opt/app-root/src/data
    memory=512m
    port=18080
    ;;
  java)
    context="$root/northwater-java"
    image=northwater-java:ci
    data_mount=/deployments/data
    memory=768m
    port=18081
    ;;
  *)
    echo "usage: verify-image.sh python|java" >&2
    exit 2
    ;;
esac

name="northwater-${kind}-verify-$$"
data=$(mktemp -d)
tmp=$(mktemp -d)
cookies=$(mktemp)
# The host directory stands in for an emptyDir. Mode 777 lets the container uid write it.
chmod 777 "$data" "$tmp"

cleanup() {
  status=$?
  if [ "$status" -ne 0 ]; then
    "$runtime" logs "$name" || true
  fi
  "$runtime" rm -f "$name" >/dev/null 2>&1 || true
  rm -rf "$data" "$tmp"
  rm -f "$cookies"
  trap - EXIT
  exit "$status"
}
trap cleanup EXIT

"$runtime" build --pull -t "$image" "$context"
"$runtime" run -d --name "$name" \
  --read-only \
  --user 1000860000:0 \
  --memory "$memory" \
  -v "$data:$data_mount" \
  -v "$tmp:/tmp" \
  -p "127.0.0.1:${port}:8080" \
  "$image"

uid=$("$runtime" exec "$name" sh -c 'while read -r key value _; do [ "$key" = "Uid:" ] && echo "$value" && break; done < /proc/self/status')
if [ "$uid" != 1000860000 ]; then
  echo "expected uid 1000860000, got ${uid:-unknown}" >&2
  exit 1
fi

ready=
for _ in $(seq 1 90); do
  # Command substitution strips the trailing newline, so the body "ok\n" compares as ok.
  # A pipe into grep -q returns 141 under pipefail when grep closes early.
  if [ "$(curl -fsS "http://127.0.0.1:${port}/healthz" 2>/dev/null || true)" = ok ]; then
    ready=yes
    break
  fi
  sleep 1
done
if [ "$ready" != yes ]; then
  echo "timed out waiting for /healthz" >&2
  exit 1
fi

curl -fsS -o /dev/null "http://127.0.0.1:${port}/static/app.css"
page=$(curl -fsS -c "$cookies" "http://127.0.0.1:${port}/")
grep -q "Sign in" <<<"$page"
csrf=$(printf '%s' "$page" | python3 -c 'import re,sys; html=sys.stdin.read(); match=re.search(r"""name="csrf" value="([^"]+)""", html); sys.exit("csrf missing") if match is None else print(match.group(1))')
home=$(curl -fsS -c "$cookies" -b "$cookies" -L \
  --data-urlencode "csrf=${csrf}" \
  --data-urlencode "email=avery@northwater.demo" \
  --data-urlencode "password=northwater" \
  "http://127.0.0.1:${port}/login")
grep -q "Everyday Checking" <<<"$home"

if [ "$kind" = java ]; then
  cmdlines=$("$runtime" exec "$name" sh -c 'for f in /proc/[0-9]*/cmdline; do tr "\0" " " < "$f"; echo; done')
  case "$cmdlines" in
    *--enable-native-access=ALL-UNNAMED*) ;;
    *)
      echo "java process is missing --enable-native-access=ALL-UNNAMED" >&2
      exit 1
      ;;
  esac
fi
