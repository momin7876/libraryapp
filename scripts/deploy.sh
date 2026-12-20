#!/usr/bin/env bash
# Deploys LibraryApp to Kubernetes.
# Usage: DOCKERHUB_USER=yourname IMAGE_TAG=5 bash scripts/deploy.sh
set -euo pipefail
: "${DOCKERHUB_USER:?set DOCKERHUB_USER}"
: "${IMAGE_TAG:?set IMAGE_TAG}"
cd "$(dirname "$0")/.."

OUT=$(mktemp -d)
for f in k8s/*.yaml; do
  sed "s|IMAGE_USER|${DOCKERHUB_USER}|g; s|IMAGE_TAG|${IMAGE_TAG}|g" "$f" > "$OUT/$(basename "$f")"
done

kubectl apply -f "$OUT/"
for d in postgres catalog-service borrow-service frontend; do
  kubectl rollout status deployment/$d -n library --timeout=300s
done
kubectl get deploy,pods,svc,hpa,pvc -n library -o wide
kubectl get pv library-postgres-pv
rm -rf "$OUT"
