# Microservices E‑Commerce — EKS (Project)

This repository contains a sample microservices e‑commerce application prepared for deployment to AWS EKS (Learner Lab constraints). It includes Terraform for cluster provisioning, Dockerfiles and source for the microservices, and Kubernetes manifests for application + monitoring (Prometheus & Grafana).

Clone this repository

```bash
# using GitHub CLI (recommended)
gh repo clone SalemDevLouy/e-commerce_devops

# or using git
git clone https://github.com/SalemDevLouy/e-commerce_devops.git
cd e-commerce_devops/Project
```

Purpose
- Provide a reproducible EKS-based microservices stack for learning and demonstration.
- Show Terraform-managed EKS (native resources), container image build & push to ECR, Kubernetes deployment, and observability with Prometheus + Grafana.

Contents (high-level)
- `Project/terraform/` — Terraform code for EKS, VPC and related infra (uses lab-provided IAM role ARNs; do NOT create new IAM roles in the lab).
- `Project/monitoring/` — Prometheus & Grafana manifests (ConfigMaps for provisioning datasources + dashboards, Prometheus `prometheus.yml`).
- `src/` or `Project/src/` — service source folders (each service has Dockerfile and build scripts).
- `Project/.gitignore` — recommended ignores for this project.
- `RUNNING.md`, `PROJECT_MAP.md`, `FINAL_REPORT*.md` — runbook and documentation files.

Prerequisites
- AWS CLI configured with access to the Learner Lab environment.
- kubectl installed and configured.
- Terraform (>= 1.0) installed for infra provisioning.
- Docker (or build system) to build images and push to ECR.

Quick start (recommended demo flow)

1) Provision (Terraform)

   Note: The lab environment already provides role ARNs in `Project/terraform/eks.tf`. Do not create or modify IAM roles in the lab.

   ```bash
   cd Project/terraform
   terraform init
   terraform apply -auto-approve
   ```

   After apply, the EKS cluster name and region will be available in outputs. Update your kubeconfig:

   ```bash
   aws eks update-kubeconfig --region <REGION> --name <CLUSTER_NAME>
   kubectl get nodes -o wide
   ```

2) Build and push service images (example)

   Each service folder under `Project/src/<service>/` contains a `Dockerfile`. Example build & push (set your ECR repo appropriately):

   ```bash
   # build
   docker build -t <ECR_REPO_URI>/<service>:latest .
   # login and push (example using AWS ECR)
   aws ecr get-login-password --region <REGION> | docker login --username AWS --password-stdin <ACCOUNT_ID>.dkr.ecr.<REGION>.amazonaws.com
   docker push <ECR_REPO_URI>/<service>:latest
   ```

3) Deploy to Kubernetes

   Apply manifests in `Project/` (use the `ecommerce` namespace for app, `monitoring` for monitoring).

   ```bash
   # create namespaces (if manifests do not already create them)
   kubectl create namespace ecommerce || true
   kubectl create namespace monitoring || true

   # apply application manifests
   kubectl apply -f kububernetes/ -n ecommerce

   # apply monitoring manifests
   kubectl apply -f Project/monitoring/ -n monitoring
   ```

4) Accessing Grafana & Prometheus (recommended in Lab)

   In the Learner Lab, LoadBalancer external endpoints can be flaky. Use local `kubectl port-forward` for reliable access:

   ```bash
   kubectl -n monitoring port-forward svc/grafana 3000:3000
   kubectl -n monitoring port-forward svc/prometheus 9090:9090
   ```

   - Grafana: http://127.0.0.1:3000  (default admin: `admin` / password in `grafana-secrets` eg. `admin123`)
   - Prometheus: http://127.0.0.1:9090

   To run these in background you can use `nohup` and save the PID (example test only):

   ```bash
   # Start and save logs/pid (example)
   nohup kubectl -n monitoring port-forward svc/grafana 3000:3000 > /tmp/grafana-pf.log 2>&1 & echo $! > /tmp/grafana-pf.pid
   nohup kubectl -n monitoring port-forward svc/prometheus 9090:9090 > /tmp/prom-pf.log 2>&1 & echo $! > /tmp/prom-pf.pid
   ```

5) Accessing the frontend

   Option A — ELB (if available):

   ```bash
   kubectl -n ecommerce get svc frontend -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'
   ```

   Option B — Local port-forward and map backend hostnames (recommended if ELB is flaky):

   ```bash
   kubectl -n ecommerce port-forward svc/frontend 3000:3000
   # forward backend services the frontend calls and add /etc/hosts entries mapping those hostnames to 127.0.0.1
   kubectl -n ecommerce port-forward svc/cart-service 3003:3000
   ```

Troubleshooting
- Grafana panels show "No data":
  - Confirm Prometheus targets: visit http://127.0.0.1:9090/targets and ensure `kube-state-metrics` and `node-exporter` are UP.
  - If dashboards are provisioned via ConfigMaps, you must update the `grafana-dashboards` ConfigMap and restart Grafana (provisioned dashboards cannot be saved via the Grafana UI).

- Scheduling errors `FailedScheduling: Too many pods` in the Learner Lab (single small node):
  - Temporarily scale down non-critical deployments to free capacity, deploy the critical pods (monitoring), then scale services back up.

Security notes
- Do not commit sensitive files (kubeconfig, `terraform.tfvars` with secrets, `.env` files, exported credentials). Use `.gitignore` (provided) and keep secrets out of repo.

Push to GitHub (quick reference)

```bash
cd Project
git init              # if not yet a repo
git add .gitignore
git add .             # review before adding or use `git add -n .` to preview
git commit -m "Initial import: project artifacts + .gitignore"
git branch -M main
git remote add origin git@github.com:YOUR_USERNAME/YOUR_REPO.git
git push -u origin main
```

What I can add next
- `scripts/start-portforwards.sh` and `scripts/stop-portforwards.sh` to automate port-forwards and save PIDs/logs.
- A minimal CI-friendly `Makefile` with build/push/deploy targets.
- Convert README or reports to PDF for teacher submission.

Contact / Notes
- This project was tailored for the AWS Learner Lab constraints (no IAM changes, use lab role ARNs). If you want me to commit the changes and push to a remote, tell me the remote URL or provide push access and I can run the git commands for you.
# E-Commerce DevOps Project

## 🚀 نظرة عامة على المشروع

هذا المشروع يهدف إلى أتمتة نشر تطبيق E-Commerce على AWS باستخدام:
- **Terraform**: لإنشاء البنية التحتية (Infrastructure as Code)
- **Kubernetes (EKS)**: لإدارة الحاويات
- **Jenkins**: لـ CI/CD Pipeline
- **Prometheus & Grafana**: للمراقبة
- **AWS CloudWatch**: لجمع السجلات والمقاييس

## 📁 هيكل المشروع

```
Project/
├── E-Commerce_Web_Application/    # التطبيق الأصلي
│   ├── front-end/                 # واجهة المستخدم (React/Vite)
│   ├── User/                      # خدمة المستخدمين
│   ├── Product/                   # خدمة المنتجات
│   └── Cart/                      # خدمة سلة التسوق
├── terraform/                     # ملفات Terraform
│   ├── provider.tf               # إعدادات AWS Provider
│   ├── variables.tf              # المتغيرات
│   ├── vpc.tf                    # شبكة VPC
│   ├── security-groups.tf        # مجموعات الأمان
│   ├── eks.tf                    # EKS Cluster
│   ├── rds.tf                    # قاعدة البيانات RDS
│   ├── ecr.tf                    # ECR Repositories
│   └── outputs.tf                # المخرجات
├── kubernetes/                    # ملفات Kubernetes
│   ├── namespace.yaml            # Namespace و ConfigMap
│   ├── secrets.yaml              # الأسرار
│   ├── frontend-deployment.yaml  # نشر الواجهة
│   ├── user-service-deployment.yaml
│   ├── product-service-deployment.yaml
│   ├── cart-service-deployment.yaml
│   └── ingress.yaml              # Ingress و HPA
├── jenkins/                       # ملفات Jenkins
│   ├── Jenkinsfile               # Pipeline الرئيسي
│   └── Jenkinsfile-terraform     # Pipeline للبنية التحتية
└── monitoring/                    # ملفات المراقبة
    ├── prometheus.yml            # إعدادات Prometheus
    ├── prometheus-rules.yml      # قواعد التنبيه
    ├── prometheus-deployment.yaml
    ├── grafana-deployment.yaml
    ├── cloudwatch-agent-config.json
    └── cloudwatch-deployment.yaml
```

## 🔧 المتطلبات الأساسية

- AWS CLI مثبت ومكون
- Terraform >= 1.0.0
- kubectl
- Docker
- حساب AWS Learner Lab

## 🚀 خطوات التشغيل

### 1. إعداد AWS Credentials

```bash
# تصدير credentials من AWS Learner Lab
export AWS_ACCESS_KEY_ID="your-access-key"
export AWS_SECRET_ACCESS_KEY="your-secret-key"
export AWS_SESSION_TOKEN="your-session-token"
export AWS_DEFAULT_REGION="us-east-1"
```

### 2. إنشاء البنية التحتية باستخدام Terraform

```bash
cd Project/terraform

# نسخ ملف المتغيرات
cp terraform.tfvars.example terraform.tfvars
# تعديل terraform.tfvars بقيمك الخاصة

# تهيئة Terraform
terraform init

# معاينة التغييرات
terraform plan

# تطبيق التغييرات
terraform apply
```

### 3. إعداد kubectl للاتصال بـ EKS

```bash
# تحديث kubeconfig
aws eks update-kubeconfig --region us-east-1 --name ecommerce-eks-cluster

# التحقق من الاتصال
kubectl get nodes
```

### 4. نشر التطبيق على Kubernetes

```bash
cd Project/kubernetes

# إنشاء Namespace والإعدادات
kubectl apply -f namespace.yaml
kubectl apply -f secrets.yaml

# نشر الخدمات
kubectl apply -f frontend-deployment.yaml
kubectl apply -f user-service-deployment.yaml
kubectl apply -f product-service-deployment.yaml
kubectl apply -f cart-service-deployment.yaml

# نشر Ingress
kubectl apply -f ingress.yaml

# التحقق من الـ Pods
kubectl get pods -n ecommerce
```

### 5. نشر نظام المراقبة

```bash
cd Project/monitoring

# نشر Prometheus
kubectl apply -f prometheus-deployment.yaml

# نشر Grafana
kubectl apply -f grafana-deployment.yaml

# نشر CloudWatch Agent
kubectl apply -f cloudwatch-deployment.yaml

# التحقق من الخدمات
kubectl get services -n monitoring
```

### 6. إعداد Jenkins

1. قم بتثبيت Jenkins على EC2 أو استخدم Jenkins داخل Kubernetes
2. قم بتثبيت الإضافات:
   - Kubernetes CLI Plugin
   - AWS Credentials Plugin
   - Docker Pipeline Plugin
3. أضف credentials:
   - `aws-credentials`: AWS Access Key و Secret Key
   - `aws-account-id`: رقم حساب AWS
4. أنشئ Pipeline جديد باستخدام `jenkins/Jenkinsfile`

## 📊 الوصول للخدمات

بعد النشر، يمكنك الوصول للخدمات:

```bash
# الحصول على عنوان Load Balancer للواجهة
kubectl get svc frontend -n ecommerce

# الحصول على عنوان Prometheus
kubectl get svc prometheus -n monitoring

# الحصول على عنوان Grafana
kubectl get svc grafana -n monitoring
```

## 🔐 الأمان

- تأكد من تغيير كلمات المرور الافتراضية في:
  - `terraform/terraform.tfvars`
  - `kubernetes/secrets.yaml`
  - `monitoring/grafana-deployment.yaml`
- استخدم AWS Secrets Manager لتخزين الأسرار في الإنتاج
- قيّد الوصول في Security Groups

## 🧹 تنظيف الموارد

```bash
# حذف موارد Kubernetes
kubectl delete -f kubernetes/
kubectl delete -f monitoring/

# حذف البنية التحتية
cd terraform
terraform destroy
```

## 📝 ملاحظات مهمة

1. **AWS Learner Lab**: الـ Session تنتهي بعد فترة، تأكد من تجديد credentials
2. **التكلفة**: تأكد من حذف الموارد بعد الانتهاء لتجنب رسوم إضافية
3. **الإنتاج**: هذا الإعداد للتطوير، للإنتاج أضف:
   - Multi-AZ للـ RDS
   - HTTPS/TLS
   - Network Policies
   - Pod Security Policies
