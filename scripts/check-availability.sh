#!/usr/bin/env bash
# Calls the frontend twice per second and prints status code + app version.
# Usage: bash scripts/check-availability.sh [url] [seconds]   (default: NodePort, 120 s)
# Uses the NodePort (not port-forward) so requests are shared between pods, like real traffic.
URL=${1:-http://$(minikube ip):30080}
DURATION=${2:-120}
ok=0; fail=0; end=$((SECONDS + DURATION))
trap 'echo; echo "Summary: $ok successful, $fail failed"; exit 0' INT
while [ $SECONDS -lt $end ]; do
  body=$(curl -s -m 2 -w "\n%{http_code}" "$URL/")
  code=$(echo "$body" | tail -1)
  ver=$(echo "$body" | grep -o "LibraryApp v[0-9.]*" | head -1)
  if [ "$code" = "200" ]; then ok=$((ok+1)); else fail=$((fail+1)); fi
  echo "$(date -u +%H:%M:%S) HTTP $code $ver"
  sleep 0.5
done
echo "Summary: $ok successful, $fail failed"
