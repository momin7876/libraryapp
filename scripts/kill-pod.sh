#!/usr/bin/env bash
# Deletes one pod of a deployment to simulate a crash. Usage: bash scripts/kill-pod.sh [app]  (default frontend)
APP=${1:-frontend}
POD=$(kubectl get pods -n library -l app="$APP" -o jsonpath='{.items[0].metadata.name}')
echo "$(date -u +%H:%M:%S) deleting pod $POD"
kubectl delete pod "$POD" -n library --wait=false
kubectl get pods -n library -l app="$APP" -w
