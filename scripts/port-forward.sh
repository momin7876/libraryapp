#!/usr/bin/env bash
# Opens the app, Grafana and Prometheus on the EC2 public IP:
#   :5000 LibraryApp   :3000 Grafana   :9090 Prometheus
# JENKINS_NODE_COOKIE stops Jenkins from killing these when the build finishes.
pkill -f "kubectl port-forward" || true
sleep 1
export JENKINS_NODE_COOKIE=dontKillMe
pf() { nohup kubectl port-forward --address 0.0.0.0 "$@" > "/tmp/pf-$(echo "$2" | tr '/' '-').log" 2>&1 & }
pf -n library    svc/frontend 5000:5000
if kubectl get ns monitoring >/dev/null 2>&1; then
  pf -n monitoring svc/monitoring-grafana 3000:80
  pf -n monitoring svc/monitoring-kube-prometheus-prometheus 9090:9090
fi
sleep 3
echo "Port-forwards running:"; pgrep -af "kubectl port-forward" || true
