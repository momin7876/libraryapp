#!/usr/bin/env bash
# Runs the load test at 10, 50 and 150 users (3 minutes each) and saves CSV files.
# Usage: bash scripts/run-locust.sh before     (or: after)
LABEL=${1:?give a label, e.g. before or after}
# NodePort goes through the Service, so traffic is shared between all frontend pods
HOST=${HOST:-http://$(minikube ip):30080}
mkdir -p results
for USERS in 10 50 150; do
  echo "=== $LABEL: $USERS users ==="
  locust -f load/locustfile.py --headless -u "$USERS" -r 10 -t 3m --host "$HOST" \
         --csv "results/${LABEL}_${USERS}" --only-summary
  kubectl get hpa,deploy -n library
  sleep 30
done
python3 scripts/summarize-locust.py
