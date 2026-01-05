# تقرير نهائي — مشروع E‑Commerce على EKS (للنقـل إلى المعلم)

التاريخ: 2026-01-04
الطالب: (ضع اسمك هنا)
المشروع: Microservices E‑Commerce on AWS EKS — Terraform + Kubernetes + Monitoring

---
## ملخّص تنفيذي

هذا المشروع يقدّم بنية تحتية لتطبيق تجارة إلكترونية متعدد الخدمات (microservices) تعمل على Amazon EKS، مع نشر الخدمات الأساسية، تدفـق التدفق CI/CD افتراضي، ومكدّس رصد يعتمد على Prometheus وGrafana. تم تنفيذ المتطلبات التالية وفق قيود مختبر المتدرّب:
- استخدام موارد EKS أصلية عبر Terraform (دون إنشاء/تعديل موارد IAM أو IRSA/OIDC). تم استخدام أدوار IAM مُقدّمة من المختبر عبر ARNs داخل ملفات Terraform.
- نشر خدمات المايكروسرفيس (frontend, user, product, cart, payment, recommendation, etc.) إلى الـ cluster.
- إعداد Prometheus + Grafana للمراقبة، وركّب kube-state-metrics و node-exporter لضمان وجود مقاييس العقد والحالة.
- تجهيز واجهات الوصول (Grafana/Prometheus) محلياً عبر kubectl port-forward لأنه في بيئة Learner Lab قد تكون LoadBalancers غير موثوقة.

النتيجة: لوحة Grafana تعرض الآن مقاييس حية (pods, CPU, memory) بعد إصلاح مراجع المقاييس وتوفير node-exporter، والواجهة الأمامية (frontend) تعمل على الـ cluster ويمكن الوصول إليها عبر ELB أو محلياً عبر port‑forward.

---
## الأهداف التفصيلية
- بناء وإعداد cluster EKS عبر Terraform باستخدام role ARNs مقدّمة من المختبر.
- بناء صور Docker للخدمات ورفعها إلى ECR.
- نشر التطبيقات على Kubernetes (Deployments, Services, ConfigMaps, Secrets).
- إنشاء Prometheus وGrafana وتهيئتهما لمراقبة الكلاستر والتطبيق.
- حل مشكلة "No data" في Grafana (تحليل السبب: غياب مقاييس الحاوية/العقدة) وإصلاحها.
- توفير دليل تشغيل مختصر لفتح UIs محلياً أو عبر LoadBalancer.

---
## بنية ونقاط رئيسية
- البنية: EKS (1 node صغير في مختبر المتدرّب) + NodeGroup
- التطبيقات: Kubernetes Deployments في namespace `ecommerce`.
- المراقبة: `monitoring` namespace يحوي Prometheus (Deployment + ConfigMap)، Grafana (Deployment + provisioning via ConfigMaps)، kube-state-metrics و node-exporter (DaemonSet).
- الوصول: بسبب قيود المختبر، استخدمت محلياً `kubectl port-forward` لفتح:
  - Grafana → http://127.0.0.1:3000
  - Prometheus → http://127.0.0.1:9090
- المصادقة: Grafana admin: `admin` / `admin123` (مخزّن كمفتاح في secret `grafana-secrets`).

---
## الأعمال المنفَّذة (خطوات تقنية رئيسية)
1. Terraform
   - عدّلت وطبّقت موارد EKS باستخدام `aws_eks_cluster` و`aws_eks_node_group` مع استخدام ARNs مُوفّرة من قِبل المختبر.
   - أُبقيت على public endpoint للاتصال بـ kubectl.

2. صور التطبيقات
   - بناء صور Docker ودفعها إلى ECR (مسار الصور في manifests: `715510361652.dkr.ecr.us-east-1.amazonaws.com/ecommerce-devops/<service>:latest`).

3. نشر الـ Kubernetes
   - طبّقت Deployments وServices لكل خدمة في `ecommerce` namespace.
   - تم ضبط readiness/liveness probes على الـ frontend.

4. المراقبة
   - نشرت Prometheus (v2.47.0) وGrafana (v10.2.0).
   - أنشأنا ConfigMaps للـ `prometheus.yml` وprometheus-rules، وConfigMaps لتوفير dashboards/datasources إلى Grafana.
   - انتبهت لوحظات: بعض dashboard panels كانت تعتمد على مقاييس container_* غير موجودة؛ استبدلت الاستعلامات إلى node-level metrics وأضفت node-exporter.

5. حل المشكلات
   - kube-state-metrics ثبت وبدأ Prometheus في جلب kube_* metrics.
   - node-exporter تم نشره كـ DaemonSet، ثم تمت إضافة scrape job إلى `prometheus-config` وطلب إعادة تحميل (reload) Prometheus.
   - تم تعديل ConfigMap الخاص بـ Grafana dashboards (بدلاً من محاولة POST عبر API لأنّها dashboards provisioned).
   - بسبب سعة العقدة المحدودة، اضطررت مؤقتًا لتخفيض بعض Deployments (مثل `cart-service`) لفراغ سعة scheduler ومن ثم إعادة رفع `frontend`.

---
## التحقق والنتائج
- Prometheus: رؤيّة أهداف scrape تظهر `kube-state-metrics` و`node-exporter` كـ UP.
- Grafana: لوحة "E-Commerce Application Dashboard" تعرض قيمًا لـ Running Pods، Average CPU، Average Memory بعد تعديل الاستعلامات لاستخدام node metrics.
- Frontend: أصبح pod الـ frontend Running وReady. الخدمة من نوع LoadBalancer ولها ELB hostname تمّ استخراجه.
- Local access: أنشأت port-forwards (مؤقتة) إلى Grafana وPrometheus للتحقق السريع في بيئة المختبر.

---
## قضايا معروفة وقيود
1. سعة العقدة: كلاستر المختبر صغير (عقدة واحدة) — يجلب قيودًا من نوع "Too many pods" عند نشر العديد من الأدوات (Prometheus, Grafana, app pods). حُلَّت مؤقتًا بتخفيض بعض الخدمات.
2. aws-cni: ظهرت أخطاء سابقة `FailedCreatePodSandBox: failed to assign an IP` — متعلقة بتخصيص IP من CNI، قد تحتاج مراقبة aws-node logs عند تكرارها.
3. الوصول الخارجي: ELB في بيئة المختبر قد يتأخر أو يكون متقلبًا لذلك أوصيت واستخدمت port-forward محليًّا للوصول الموثوق.
4. Provisioned dashboards: لا يمكن تعديل dashboard المزوَّد عبر API — يجب تعديل ConfigMap ثم إعادة تحميل/provision.

---
## كيف يستخدم المُعلّم المشروع — تعليمات سريعة
انظر الملف `RUNNING.md` في جذر المستودع الذي أنشأته، يحتوي على تعليمات كاملة. ملخّص مختصر:

1. إعداد kubeconfig وAWS:
```bash
aws eks update-kubeconfig --region <AWS_REGION> --name <CLUSTER_NAME>
kubectl get nodes
```

2. فتح Grafana محلياً:
```bash
kubectl -n monitoring port-forward svc/grafana 3000:3000
# زيارة http://127.0.0.1:3000
# user: admin  password: admin123
```

3. فتح Prometheus محلياً:
```bash
kubectl -n monitoring port-forward svc/prometheus 9090:9090
# زيارة http://127.0.0.1:9090
```

4. فتح الواجهة الأمامية:
- أفضل: زيارة ELB hostname المستخرج عبر `kubectl -n ecommerce get svc frontend -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'`
- بديل: port-forward للـ frontend و/أو للـ backends ثم استخدم `/etc/hosts` محليًا كما في `RUNNING.md`.

---
## توصيات مستقبلية
- توسيع الكلاستر (إضافة Node) لاختبار الحمل الحقيقي وإزالة قيود pod density.
- تفعيل حل لمقاييس مستوى الحاوية (cAdvisor أو kubelet metrics) إن احتجنا دقة أعلى للـ container_* metrics.
- إعداد CI/CD حقيقي (Jenkinsfile أو GitHub Actions) لنشر الصور وتهيئة الـ manifests تلقائيًا.
- تحسين provisioning ونسخ احتياطية لبيانات Prometheus إذا أردنا حفظ معدلات زمنية طويلة.

---
## ملاحق: أهم الملفات المعدّلة/المضافة
- `Project/terraform/eks.tf` — يحتوي على تعريفات الـ EKS مع role ARNs من المختبر.
- `Project/monitoring/prometheus-deployment.yaml` — Prometheus + ConfigMaps + RBAC.
- `Project/monitoring/grafana-deployment.yaml` — Grafana provisioning, datasources, dashboards (ConfigMaps).
- `RUNNING.md` — دليل تشغيل (مضاف الآن إلى المستودع).
- `FINAL_REPORT.md` — هذا الملف.

---
إذا رغبت، أستطيع الآن:
- توليد نسخة PDF من هذا التقرير.
- إنشاء سكربت في `scripts/` لتشغيل port‑forwards تلقائيًا.
- كتابة موجز عرض تقديمي (slides) لشرح المشروع في العرض الشفوي.

بالتوفيق — أخبرني أيّ مخرج إضافي تريده (PDF, Slides, script) وسأجريه فورًا.