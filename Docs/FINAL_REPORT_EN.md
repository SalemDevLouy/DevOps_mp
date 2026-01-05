# Final Report — Microservices E‑Commerce on EKS

Date: 2026-01-04
Student: (put your name here)
Project: Microservices E‑Commerce on AWS EKS — Terraform, Kubernetes & Monitoring

---
## Executive Summary

This project delivers an end-to-end microservices e-commerce platform deployed on Amazon EKS. The work includes infrastructure provisioning using Terraform (native EKS resources), container image management, Kubernetes manifests for application deployment, and a monitoring stack built with Prometheus and Grafana. The implementation was constrained by the Learner Lab rules: no creation/modification of IAM resources, no IRSA/OIDC usage — instead, pre-provisioned IAM role ARNs provided by the lab were referenced in Terraform.

Key outcomes:
- A working EKS cluster was provisioned and the microservices were deployed into the `ecommerce` namespace.
- Prometheus and Grafana were deployed to a `monitoring` namespace, with kube-state-metrics and node-exporter added so Prometheus scrapes node and cluster metrics.
- Grafana dashboards were provisioned and updated so panels show live CPU, memory and pod counts.
- Local access via `kubectl port-forward` was used for reliable UI access in the lab environment (Grafana at http://127.0.0.1:3000, Prometheus at http://127.0.0.1:9090).

---
## Goals
- Provision an EKS cluster using native Terraform resources and provided role ARNs (no IAM creation).
- Build and push Docker images to ECR and deploy microservices to Kubernetes.
- Deploy a monitoring stack (Prometheus & Grafana) and ensure dashboards show meaningful metrics.
- Diagnose and fix missing metrics in Grafana dashboards.
- Provide a short runbook so the teacher can reproduce and inspect the system.

---
## Architecture Overview
- Infrastructure: AWS EKS cluster (single small node in Learner Lab) created via Terraform.
- Kubernetes workloads:
  - Namespace `ecommerce`: microservices (frontend, user, product, cart, etc.) as Deployments and Services.
  - Namespace `monitoring`: Prometheus (Deployment + ConfigMap), Grafana (Deployment + provisioned dashboards/datasources via ConfigMaps), kube-state-metrics (Deployment), node-exporter (DaemonSet).
- Monitoring dataflow: node-exporter + kube-state-metrics → Prometheus → Grafana.
- Access patterns: Because ELBs in the lab can be flaky, I used `kubectl port-forward` for reliable local access to Grafana and Prometheus.

---
## Tasks Completed
1. Terraform and cluster
   - Wrote and applied Terraform using `aws_eks_cluster` and `aws_eks_node_group` resources and used the lab-provided IAM role ARNs.
   - Ensured cluster control plane endpoint is public for kubectl access (per lab requirements).

2. Container images
   - Built Docker images for services and pushed them to ECR. Manifests reference images at `715510361652.dkr.ecr.us-east-1.amazonaws.com/ecommerce-devops/<service>:latest`.

3. Kubernetes manifests
   - Deployed Deployments, Services, ConfigMaps and Secrets for all services under `ecommerce`.
   - Implemented readiness and liveness probes for the frontend.

4. Monitoring
   - Deployed Prometheus v2.47.0 and Grafana v10.2.0.
   - Created `prometheus-config` ConfigMap with scrape jobs, and `prometheus-rules` for a few alerts.
   - Provisioned Grafana with a Prometheus datasource and a dashboard (via ConfigMaps).
   - Installed `kube-state-metrics` and `node-exporter`. Updated Prometheus scrape config to include node-exporter and reloaded Prometheus.

5. Troubleshooting and fixes
   - Root cause: Grafana panels for CPU/memory were querying container-level metrics (container_*), which weren’t available. Solutions:
     - Added node-exporter as a metric source and updated Prometheus scrape config.
     - Modified dashboard queries to use node-level metrics (node_cpu_seconds_total, node_memory_*). Saved the updated dashboard via the `grafana-dashboards` ConfigMap because provisioned dashboards can’t be saved through the Grafana API.
   - Resolved node-exporter image pull issue (corrected image to `quay.io/prometheus/node-exporter:v1.6.1`).
   - Addressed scheduling capacity issues on the single node by temporarily scaling non-critical Deployments (e.g. `cart-service`) down so monitoring DaemonSets/Pods could schedule; then restored the services.

---
## Verification & Results
- Prometheus: Targets for `kube-state-metrics` and `node-exporter` are UP and returning metrics (e.g., `count(kube_pod_info)`, `node_uname_info`).
- Grafana: The provisioned "E‑Commerce Application Dashboard" displays Running Pods, Average CPU and Average Memory after dashboard queries were adjusted to node-level metrics.
- Frontend: The frontend Deployment is Running and Ready; the Service is type LoadBalancer and has an ELB hostname (extracted via kubectl). Local access via `kubectl port-forward` works for interactive checks.

---
## Known Issues & Constraints
- Single-node capacity: The lab cluster contains a single small node so pod density is limited. This required temporary scaling down of services to free scheduling capacity for monitoring components.
- CNI / IP assignment: There were intermittent errors `FailedCreatePodSandBox: failed to assign an IP address` observed during development, indicating potential aws-vpc-cni issues. If repeated, inspect `aws-node` logs.
- Provisioned dashboards: Grafana does not allow saving provisioned dashboards via API; the ConfigMap must be updated to change them.
- ELB instability: In the Learner Lab ELBs may be flaky or slow; port-forward is recommended for reliable interactive access.

---
## Runbook (short)
Detailed step-by-step instructions are available in the repository at `RUNNING.md`. Summary:
1. Configure kubeconfig for the EKS cluster:
```bash
aws eks update-kubeconfig --region <AWS_REGION> --name <CLUSTER_NAME>
kubectl get nodes
```
2. Port-forward Grafana and Prometheus locally (each in a separate terminal):
```bash
kubectl -n monitoring port-forward svc/grafana 3000:3000
kubectl -n monitoring port-forward svc/prometheus 9090:9090
```
3. Access the frontend:
- Via ELB: `kubectl -n ecommerce get svc frontend -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'` then open the hostname in a browser.
- Or port-forward the frontend and backend services to localhost and (optionally) add /etc/hosts entries so the frontend’s internal service hostnames resolve locally.

---
## Recommendations
- Add at least one more worker node to the EKS cluster to avoid pod density limits during testing.
- If container-level metrics are required, add cAdvisor or configure kubelet scraping (be mindful this increases resource usage).
- Automate image builds and Kubernetes deployments with a CI/CD pipeline (Jenkins or GitHub Actions).
- Consider persistent storage or a remote TSDB for Prometheus if long-term metric retention is needed.

---
## Appendix — Important files & locations
- `Project/terraform/eks.tf` — Terraform EKS config (uses provided role ARNs).
- `Project/monitoring/prometheus-deployment.yaml` — Prometheus deployment, ConfigMaps and RBAC.
- `Project/monitoring/grafana-deployment.yaml` — Grafana deployment and provisioning ConfigMaps.
- `RUNNING.md` — Runbook for starting and accessing services locally.
- `FINAL_REPORT_EN.md` — This file.

---
If you want, I can generate a PDF of this report or create a short slide deck for a teacher presentation. Which output would you prefer next?