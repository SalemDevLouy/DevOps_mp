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
