#!/usr/bin/env bash
echo "$(date -u +%H:%M:%S) stopping load generators"
kubectl delete pod -n library -l role=load --wait=false
kubectl get pods -n library
