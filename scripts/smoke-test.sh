#!/usr/bin/env bash
# Checks the deployed frontend answers through its NodePort.
set -euo pipefail
URL="http://$(minikube ip):30080"
for i in $(seq 1 30); do
  if curl -sf "$URL/health" && curl -sf "$URL/" | grep -q "LibraryApp v"; then
    echo; echo "Smoke test passed: $URL"; exit 0
  fi
  sleep 2
done
echo "Smoke test FAILED: $URL"; exit 1
