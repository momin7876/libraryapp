#!/usr/bin/env bash
# Removes everything the pipeline created.
# Every delete has a timeout so the stage can never hang forever.
set -x
cd "$(dirname "$0")/.."
T="--timeout=120s --ignore-not-found"

pkill -f "kubectl port-forward" || true

# ---- application ----
kubectl delete -f k8s/07-hpa.yaml $T
kubectl delete deployment,service --all -n library $T
kubectl delete pvc postgres-pvc -n library $T
kubectl delete secret db-credentials -n library $T
kubectl delete pv library-postgres-pv $T
kubectl delete namespace library $T

# ---- monitoring ----
# Prometheus-operator objects have finalizers; remove them first, otherwise
# deleting the namespace / CRDs waits forever once the operator is gone.
for kind in prometheus alertmanager servicemonitor podmonitor prometheusrule probe thanosruler scrapeconfig prometheusagent; do
  for obj in $(kubectl get "$kind" -A -o jsonpath='{range .items[*]}{.metadata.namespace}/{.metadata.name}{"\n"}{end}' 2>/dev/null); do
    kubectl patch "$kind" "${obj#*/}" -n "${obj%%/*}" --type=merge -p '{"metadata":{"finalizers":null}}' || true
  done
done
helm uninstall monitoring -n monitoring --wait --timeout 5m || true
kubectl delete namespace monitoring $T
kubectl get crd -o name | grep monitoring.coreos.com | xargs -r kubectl delete $T

# ---- docker ----
docker ps -a --filter "name=libraryapp" -q | xargs -r docker rm -f
docker images --format '{{.Repository}}:{{.Tag}}' | grep libraryapp | xargs -r docker rmi -f
docker image prune -f
echo "Remaining LibraryApp images:"; docker images | grep libraryapp || echo "none"
exit 0