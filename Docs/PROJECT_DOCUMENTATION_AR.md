# توثيق المشروع (عربي)

هذا الملف يشرح المشروع بالتفصيل ليتم تقديمه للمعلّم: هندسة النظام، الطوبولوجيا (topology)، ملفات القوالب المهمة، وكيفية التعامل مع الملاحظات المعروفة. ضع هذا الملف مع المواد التي ستعرضها.

التاريخ: 2026-01-04
المشروع: Microservices E‑Commerce على AWS EKS

---
## 1. ملخّص سريع
المشروع عبارة عن تطبيق تجارة إلكترونية مقسّم إلى مايكروسيرفيسز مُشغَّل على AWS EKS. البنية تحتوى على طبقة التطبيقات (`ecommerce` namespace) وطبقة المراقبة (`monitoring` namespace). تم استخدام Terraform لإنشاء الكلاستر، وKubernetes لنشر الموارد، وPrometheus+Grafana للمراقبة.

---
## 2. الهدف التعليمي
- تنفيذ ونشر تطبيق بسيط متعدد الخدمات على EKS باستخدام موارد AWS أصلية عبر Terraform.
- إعداد مراقبة عملية للتطبيق/الكلاستر (مقاييس العقد/البودز/الذاكرة/الـ CPU).
- حل مشاكل عملية في بيئة مختبر محدود الموارد (pod density, ELB flakiness).

---
## 3. الطوبولوجيا (Architecture / Topology)
- Infrastructure
  - AWS VPC
  - EKS control plane (managed) + NodeGroup (عقد عامل/worker واحدة في بيئة المختبر)
- Kubernetes
  - Namespace `ecommerce`: يحتوي على Deployments لكل خدمة (frontend, user-service, product-service, cart-service, ...)
  - Namespace `monitoring`: يحتوي على Prometheus (Deployment), Grafana (Deployment), kube-state-metrics (Deployment) و node-exporter (DaemonSet)
- الشبكات و الوصول
  - Services: معظم الخدمات من نوع ClusterIP؛ frontend من نوع LoadBalancer (ELB) لتسهيل الوصول الخارجي إن عمل ELB بشكل صحيح.
  - للوصول المحلي استخدمنا `kubectl port-forward` لربط Grafana/Prometheus/frontend إلى `localhost` بسبب تقلب ELB في بيئة المختبر.

---
## 4. بنية المستودع (المسارات المهمة)
- `Project/terraform/eks.tf` — تعريفات Terraform لإنشاء الكلاستر و NodeGroup. يتضمن استخدام ARNs لأدوار IAM مُقدّمة من المختبر (لا ينشئ IAM من الكود).
- `Project/monitoring/prometheus-deployment.yaml` — تعريف Prometheus (ConfigMap, Deployment, Service, RBAC).
- `Project/monitoring/grafana-deployment.yaml` — تعريف Grafana + ConfigMaps لتوفير datasources و dashboards.
- `src/` — يحتوي على مجلدات كل خدمة (frontend, user-service, product-service, cart-service, ...). كل مجلد عادة يحتوي Dockerfile و manifestات البناء.
- `RUNNING.md` — دليل التشغيل السريع (كيفية تسجيل الدخول إلى AWS، تحديث kubeconfig، فتح Grafana/Prometheus/frontend).
- `FINAL_REPORT.md` و `FINAL_REPORT_EN.md` — التقارير النهائية (عربي وإنجليزي).

---
## 5. ملفات التهيئة والقوالب (templates)
- Prometheus:
  - `prometheus-config` ConfigMap يحتوي `prometheus.yml`. يتضمن scrape jobs لـ prometheus (localhost), kubernetes-nodes, kubernetes-pods (annotation-based), وملحق node-exporter بعد التعديل.
  - `prometheus-rules` ConfigMap يحتوي بعض قواعد التنبيه (alerts.yml).
- Grafana:
  - `grafana-datasources` ConfigMap: provisioning لمصدر Prometheus.
  - `grafana-dashboards-config` و `grafana-dashboards` ConfigMaps: ملفات JSON للـ dashboards المزودة.
  - ملاحظة: لوحات Provisioned لا يمكن حفظها عبر واجهة API؛ يجب تعديل ConfigMap لعمل تغييرات دائمة.
- node-exporter:
  - تم نشره كـ DaemonSet (image: `quay.io/prometheus/node-exporter:v1.6.1`).
- kube-state-metrics:
  - نشر قياسي (Deployment) يسمح لـ Prometheus بجلب kube_* series.

---
## 6. خطوات التشغيل الأساسية (موجز)
1. تسجيل الدخول إلى AWS وتحديث kubeconfig:
```bash
aws eks update-kubeconfig --region <AWS_REGION> --name <CLUSTER_NAME>
kubectl get nodes
```
2. التحقق من البودات:
```bash
kubectl -n monitoring get pods -o wide
kubectl -n ecommerce get pods -o wide
```
3. فتح واجهات المراقبة محلياً (port-forward):
```bash
kubectl -n monitoring port-forward svc/grafana 3000:3000
kubectl -n monitoring port-forward svc/prometheus 9090:9090
# frontend (اختياري محلي):
kubectl -n ecommerce port-forward svc/frontend 3000:3000
```
4. إذا أردت أن تعمل الـ frontend محليًا مع الـ APIs، قم أيضاً بـ:
```bash
kubectl -n ecommerce port-forward svc/user-service 3001:3001
kubectl -n ecommerce port-forward svc/product-service 3002:3002
kubectl -n ecommerce port-forward svc/cart-service 3003:3003
```
ثم أضف مؤقتًا إلى `/etc/hosts` على جهازك:
```
127.0.0.1 user-service
127.0.0.1 product-service
127.0.0.1 cart-service
```

---
## 7. المشاكل الشائعة وطرق الحلّ
- Too many pods / Insufficient: حل مؤقت عبر تقليل replicas لخدمات غير حرجة، أو إضافة node للحل الطويل المدى.
- No data in Grafana: عادة بسبب عدم وجود مصدر للمقاييس المطلوبة — الحل: ثبت kube-state-metrics و node-exporter، ثم أضف job في `prometheus.yml` وأعد تحميل Prometheus.
- Provisioned dashboard cannot be saved: عدّل ConfigMap `grafana-dashboards` ثم أعد تشغيل Grafana أو انتظر provisioning.
- Port-forward unexpected EOF: شغّل port-forward في نافذة طرفية تفاعلية بدلاً من nohup في بعض الشبكات، أو استخدم svc بدلاً من pod.

---
## 8. نقاط العرض للمعلم (Presentation bullets)
- المتطلبات والقيود: لا تعديل IAM، استخدام ARNs جاهزة.
- ماذا تم إنجازه: Terraform + EKS، نشر المايكروسيرفيسز، Prometheus + Grafana، حلول المشكلات.
- عرض مباشر: فتح Grafana (http://127.0.0.1:3000) وعرض dashboard (Running Pods, CPU, Memory).
- إجراءات إعادة التشغيل/استعادة: كيفية استعادة cart-service أو توسيع الكلاستر.

---
## 9. توصيات لاحقة (لتحسين المشروع)
- أضف عقدة إضافية للـ EKS لتقليل مشكلات الجدولة.
- أضف CI/CD حقيقي لبناء الصور ودفعها ونشرها تلقائياً (Jenkins/GitHub Actions).
- تحسين الاحتفاظ بالمقاييس لـ Prometheus أو استخدام remote_write إلى long-term store.
- إن أردت، أضيف ملفات `scripts/` لمهام مفيدة (start/stop port-forwards, export logs).

---
## 10. ملاحق: أوامر مفيدة
- فحص البودات: `kubectl get pods -A -o wide`
- وصف pod لمراجعة الأحداث: `kubectl -n <ns> describe pod <pod-name>`
- لوجات: `kubectl -n monitoring logs deploy/grafana --tail=200`


إذا تريد، أستطيع الآن:
- توليد نسخة PDF من هذا الملف.
- إنشاء شريحة عرض (PowerPoint/PDF) مع النقاط الأساسية لهذه الوثيقة.
- إضافة سكربتات مساعدة في مجلد `scripts/`.

أخبرني ما تريد أن أفعله بعد ذلك.