#!/usr/bin/env bash
# Removes everything the pipeline created.
set -x
pkill -f "kubectl port-forward" || true
kubectl delete -f k8s/07-hpa.yaml --ignore-not-found
kubectl delete deployment,service --all -n library --ignore-not-found
kubectl delete pvc postgres-pvc -n library --ignore-not-found
kubectl delete secret db-credentials -n library --ignore-not-found
kubectl delete pv library-postgres-pv --ignore-not-found
kubectl delete namespace library --ignore-not-found
helm uninstall monitoring -n monitoring || true
kubectl delete namespace monitoring --ignore-not-found
kubectl get crd -o name | grep monitoring.coreos.com | xargs -r kubectl delete
docker ps -a --filter "name=libraryapp" -q | xargs -r docker rm -f
docker images --format '{{.Repository}}:{{.Tag}}' | grep libraryapp | xargs -r docker rmi -f
docker image prune -f
echo "Remaining LibraryApp images:"; docker images | grep libraryapp || echo "none"
