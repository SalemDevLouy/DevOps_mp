# Project Map — Microservices E‑Commerce (EKS)

This document maps the repository and explains important files and folders, plus common scenarios (deploy, debug, restore, monitoring). Use it when preparing your presentation or giving the teacher a guided walkthrough.

---
## Repo root — important files
- `RUNNING.md`  
  A step-by-step runbook to login to AWS, configure kubeconfig for the EKS cluster, and access Grafana/Prometheus/frontend. Use this for quick verification.

- `FINAL_REPORT.md` / `FINAL_REPORT_EN.md`  
  Final project reports in Arabic and English. Use one to hand in to your teacher.

- `PROJECT_DOCUMENTATION_AR.md`  
  Detailed Arabic documentation covering architecture, topology, templates and tips to present to the teacher.

- `PROJECT_MAP.md` (this file)  
  A file map and scenario guide for running and explaining the project.

- `Project/`  
  Contains subfolders for Terraform, manifests, source code and monitoring resources.

---
## Project/ directory structure (high-level)
- `Project/terraform/`  
  Terraform code used to provision the EKS cluster and related infra. Key files:
  - `eks.tf` / `main.tf` / `variables.tf` — EKS cluster and node group using native AWS EKS resources. Lab-provided IAM role ARNs are referenced here (no new IAM created).
  - `vpc.tf` / `security-groups.tf` — networking and security.

- `Project/monitoring/`  
  Manifests and ConfigMaps for monitoring stack:
  - `prometheus-deployment.yaml` — includes `prometheus-config` ConfigMap, `prometheus-rules`, Prometheus Deployment, Service, and RBAC.
  - `grafana-deployment.yaml` — Grafana Deployment, data source provisioning ConfigMap(s), dashboards ConfigMaps, and Secrets.
  - other manifests: `kube-state-metrics.yaml`, `node-exporter` manifests (if present separately).

- `Project/src/` (or `src/`)  
  Each microservice has its own folder with code, Dockerfile and build scripts (e.g. `frontend/`, `user-service/`, `product-service/`, `cart-service/`, ...).

- `scripts/` (optional)  
  Helper scripts (start/stop port-forwards, build & push images). If not present, consider adding them.

---
## Important files explained
- `Project/monitoring/prometheus-deployment.yaml`  
  - Namespace `monitoring` declaration.  
  - `prometheus-config` ConfigMap: the `prometheus.yml` content. Contains scrape_configs for Prometheus itself, `kubernetes-nodes`, `kubernetes-pods` (annotation-based discovery), and any custom jobs (e.g., node-exporter).  
  - `prometheus-rules` ConfigMap: alerting rules.  
  - Prometheus Deployment spec: container args include `--web.enable-lifecycle` so Prometheus can be reloaded. Volume mounts consume `prometheus-config` and `prometheus-rules`.  
  - Service (LoadBalancer) and RBAC (ClusterRole/ClusterRoleBinding and ServiceAccount).

- `Project/monitoring/grafana-deployment.yaml`  
  - Grafana Deployment with provisioning volumes mounted from ConfigMaps.  
  - `grafana-datasources` ConfigMap defines the Prometheus datasource for Grafana (often `http://prometheus:9090`).  
  - `grafana-dashboards-config` + `grafana-dashboards` ConfigMaps hold JSON dashboards. If a dashboard is provisioned this way, it cannot be updated via the Grafana API — change ConfigMap instead.
  - `grafana-secrets` Secret stores `GF_SECURITY_ADMIN_PASSWORD` (used for API and login checks).

- `Project/terraform/eks.tf` (or equivalent)  
  - Terraform resource definitions for `aws_eks_cluster` and `aws_eks_node_group`. IMPORTANT: this repo uses ARNs provided by the lab for cluster/node roles; do not create new IAM roles in lab environment.

- `RUNNING.md`  
  - Practical runbook: update kubeconfig, check pods, port-forward Grafana/Prometheus, access frontend via ELB or port-forward + /etc/hosts for backend hostnames.

- `FINAL_REPORT.md`, `FINAL_REPORT_EN.md`  
  - Use these for submission. They summarize objectives, steps taken, problems solved and recommendations.

---
## Common scenarios and step-by-step commands
Below are common tasks you'll present to the teacher or run during demos. Each scenario lists commands and expected outcomes.

### Scenario 1 — Quick verification (login + check pods)
1. Authenticate to AWS and update kubeconfig for EKS:
```bash
aws eks update-kubeconfig --region <AWS_REGION> --name <CLUSTER_NAME>
kubectl get nodes
```
2. Check pods in monitoring and ecommerce namespaces:
```bash
kubectl -n monitoring get pods -o wide
kubectl -n ecommerce get pods -o wide
```
Expected: Grafana/Prometheus pods Running, frontend and backend pods Running. If `Pending` check events.

### Scenario 2 — Open Grafana and Prometheus locally (recommended in lab)
Run these in separate terminals:
```bash
kubectl -n monitoring port-forward svc/grafana 3000:3000
kubectl -n monitoring port-forward svc/prometheus 9090:9090
```
- Grafana URL: http://127.0.0.1:3000  (admin/admin123)
- Prometheus URL: http://127.0.0.1:9090

### Scenario 3 — Access frontend
Option A — ELB (if available):
```bash
kubectl -n ecommerce get svc frontend -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'
# open the printed hostname in browser
```
Option B — local port-forward (and backends):
```bash
kubectl -n ecommerce port-forward svc/frontend 3000:3000
# to allow frontend to call internal hostnames from your browser, also forward backends:
kubectl -n ecommerce port-forward svc/user-service 3001:3001
kubectl -n ecommerce port-forward svc/product-service 3002:3002
kubectl -n ecommerce port-forward svc/cart-service 3003:3003
# optionally add /etc/hosts entries:
# 127.0.0.1 user-service
# 127.0.0.1 product-service
# 127.0.0.1 cart-service
```

### Scenario 4 — Debug "No data" in Grafana dashboards
1. Confirm Prometheus has kube_* series:
```bash
curl -sS 'http://127.0.0.1:9090/api/v1/query?query=count(kube_pod_info)'
```
2. If container metrics missing, ensure node-exporter and/or kubelet scraping is present:
- Deploy node-exporter as a DaemonSet.
- Patch `prometheus-config` ConfigMap to add a job for node-exporter and reload Prometheus.
3. If dashboard is provisioned, update the `grafana-dashboards` ConfigMap JSON and restart Grafana (or wait for provisioning).

### Scenario 5 — Fix scheduling capacity issues (single-node lab)
If you see `FailedScheduling: Too many pods`:
- Temporarily scale down a non-critical Deployment to free capacity, e.g.:
```bash
kubectl -n ecommerce scale deployment cart-service --replicas=0
```
- After freeing capacity, schedule the critical pods (monitoring DaemonSet or frontend), then restore the scaled-down service.

### Scenario 6 — Create Grafana API key for scripts
Use the Grafana provisioning (port-forward must be active):
```bash
curl -sS -X POST -u admin:admin123 \
  -H "Content-Type: application/json" \
  -d '{"name":"temp-read-key","role":"Viewer"}' \
  'http://127.0.0.1:3000/api/auth/keys'
```
Save the `key` from the response (shown once). Use it with `Authorization: Bearer <KEY>` for scripted requests.

---
## Templates & manifests to show in the demo
When presenting, open these files to explain configuration choices and what to change:
- `Project/monitoring/prometheus-deployment.yaml` — show `scrape_configs` and the `prometheus.yml` sections.
- `Project/monitoring/grafana-deployment.yaml` — show how provisioning works using ConfigMaps.
- `Project/terraform/eks.tf` — show the cluster and nodegroup config and explain the use of lab role ARNs.
- One `src/<service>/Dockerfile` to demonstrate how a service image is built and the image path pushed to ECR.

---
## Notes for the presentation
- Start with the architecture diagram: EKS control plane, single worker node, namespaces, services and monitoring.
- Demonstrate Grafana locally (port-forward), run a few queries live in Explore to prove data is present.
- Show the process of diagnosing "No data" and the fixes applied (node-exporter + config map changes).
- Walk through `RUNNING.md` so the teacher can reproduce the steps.

---
## Extras (optional)
- Add `scripts/start-portforwards.sh` to automate starting the recommended port-forwards and saving PIDs/logs.
- Add `docs/diagram.png` — an architecture diagram image to include in the slides or report.

---
If you want, I will now create the helper script `scripts/start-portforwards.sh` and a `scripts/stop-portforwards.sh` to start/stop the set of recommended port-forwards (Grafana, Prometheus, frontend, and backends). Say "yes" and I will add those files.