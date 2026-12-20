#!/usr/bin/env bash
# Adds one load-generator pod per minute; each one calls the CPU-heavy endpoint in a loop.
# Usage: bash scripts/load-hpa.sh [number_of_generators]   (default 4)
N=${1:-4}
for i in $(seq 1 "$N"); do
  echo "$(date -u +%H:%M:%S) starting load-$i"
  kubectl run "load-$i" -n library --image=busybox:1.36 --restart=Never --labels=role=load -- \
    /bin/sh -c "while true; do wget -q -O /dev/null http://catalog-service:5001/api/cpu; done"
  kubectl get hpa -n library
  [ "$i" -lt "$N" ] && sleep 60
done
echo "All $N generators running. Watch with: kubectl get hpa -n library -w"
