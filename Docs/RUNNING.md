# How to run the Microservices E-Commerce project and access Grafana / Prometheus / Frontend

This runbook assumes you have AWS CLI + kubectl configured and valid AWS credentials with permissions to access the EKS cluster. It documents the minimal steps to:
- login to AWS and configure kubeconfig for the cluster
- verify cluster & pods
- open Grafana and Prometheus locally (port-forward)
- access the Frontend (ELB or local port-forward)
- helpful troubleshooting tips

> Replace placeholders like `<CLUSTER_NAME>` and `<AWS_REGION>` before running commands.

## Prerequisites
- AWS CLI installed and authenticated (aws configure or AWS SSO)
- kubectl installed
- jq, curl available on your machine (optional but handy)
- Access to the repository workspace (this runbook lives at `RUNNING.md`)

## 1) Log in to AWS and configure kubeconfig

Determine the EKS cluster name and region (if you don't know them):

```zsh
aws eks list-clusters --region <AWS_REGION>
# choose the cluster name from the output
```

Update your kubeconfig to point to the EKS cluster:

```zsh
aws eks update-kubeconfig --region <AWS_REGION> --name <CLUSTER_NAME>
# verify
kubectl get nodes
kubectl get namespaces
```

If kubectl works the cluster is reachable.

## 2) Verify monitoring & app pods

Check monitoring namespace and ecommerce namespace pods:

```zsh
kubectl -n monitoring get pods -o wide
kubectl -n ecommerce get pods -o wide
kubectl get pods --all-namespaces -o wide
```

If any pod is `Pending` or `CrashLoopBackOff`, run describe + logs for diagnosis:

```zsh
kubectl -n <namespace> describe pod <pod-name>
kubectl -n <namespace> logs <pod-name> --tail=200
```

Important nodes of failure we saw:
- `FailedScheduling: Too many pods` — cluster has a single small node and reached pod density limit.
- `FailedCreatePodSandBox: failed to assign an IP address` — CNI / aws-node issue. Check `kubectl -n kube-system get pods` and `kubectl -n kube-system logs daemonset/aws-node`.

## 3) Make Grafana & Prometheus available locally (recommended)

Because LoadBalancers in the Learner Lab can be flaky, use local port-forwards. Run each command in a separate terminal tab/window, or run with nohup to background them.

Grafana (local):

```zsh
# foreground (interactive)
kubectl -n monitoring port-forward svc/grafana 3000:3000
# or background (save pid/log)
nohup kubectl -n monitoring port-forward svc/grafana 3000:3000 &> /tmp/grafana-pf.log & echo $! > /tmp/grafana-pf.pid
```

Prometheus (local):

```zsh
kubectl -n monitoring port-forward svc/prometheus 9090:9090
# or background
nohup kubectl -n monitoring port-forward svc/prometheus 9090:9090 &> /tmp/prom-pf.log & echo $! > /tmp/prom-pf.pid
```

Verify health endpoints:

```zsh
curl -sS -u admin:admin123 'http://127.0.0.1:3000/api/health'
curl -sS 'http://127.0.0.1:9090/-/healthy'
```

Grafana default admin creds (in this environment): `admin` / `admin123` (stored in the `grafana-secrets` secret in namespace `monitoring`).

### Create a Grafana API key (optional for scripts)

```zsh
curl -sS -X POST -u admin:admin123 \
  -H "Content-Type: application/json" \
  -d '{"name":"temp-read-key","role":"Viewer"}' \
  'http://127.0.0.1:3000/api/auth/keys'
# Save the returned `key` value (shown once). Use it as:
# Authorization: Bearer <KEY>
```

## 4) Access the Frontend

Option A — use the LoadBalancer (external) hostname (fast, no port-forward):

```zsh
kubectl -n ecommerce get svc frontend -o wide
# get the LB hostname
kubectl -n ecommerce get svc frontend -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'
# open in browser
# http://<ELB_HOSTNAME>
```

Option B — local port-forward (if ELB is not usable):

```zsh
kubectl -n ecommerce port-forward svc/frontend 3000:3000
# then open http://127.0.0.1:3000
```

Note: The frontend fetches backend APIs using cluster hostnames like `user-service:3001`. When you access the frontend from your laptop, those hostnames don't resolve to your machine. Two approaches:

1. Port-forward the backend services to localhost and add `/etc/hosts` entries mapping the service hostnames to 127.0.0.1 (temporary). Example:

```zsh
# in separate terminals
kubectl -n ecommerce port-forward svc/user-service 3001:3001
kubectl -n ecommerce port-forward svc/product-service 3002:3002
kubectl -n ecommerce port-forward svc/cart-service 3003:3003

# on your laptop (sudo required) add to /etc/hosts
127.0.0.1 user-service
127.0.0.1 product-service
127.0.0.1 cart-service
```

2. Deploy a small nginx reverse-proxy in the cluster that serves the frontend and proxies `/api` to the services — this avoids changing /etc/hosts. (See optional manifest below.)

## 5) Restore/scale services

If earlier we scaled down a service to free capacity (e.g. `cart-service`), restore it:

```zsh
kubectl -n ecommerce scale deployment cart-service --replicas=1
kubectl -n ecommerce rollout status deployment/cart-service --timeout=120s
```

If you need to free capacity temporarily again (single-node cluster), scale non-critical services down to 0 and restore later.

## 6) Quick Prometheus checks

Open Prometheus UI locally: http://127.0.0.1:9090 and run example queries:

- Count pods in ecommerce:
```
count(kube_pod_info{namespace="ecommerce"})
```
- Node metrics (after node-exporter is scraped):
```
node_uname_info
node_cpu_seconds_total
```

If you add scrape jobs to `prometheus-config` ConfigMap, reload Prometheus without recreating the Pod:

```zsh
kubectl -n monitoring delete pod $(kubectl -n monitoring get pod -l app=prometheus -o jsonpath='{.items[0].metadata.name}') --grace-period=0 --force || true
# or, if Prometheus supports web reload:
kubectl -n monitoring exec deploy/prometheus -- curl -sS -X POST http://127.0.0.1:9090/-/reload
```

## 7) Troubleshooting tips

- Pod stuck `Pending` with `Too many pods`:
  - Scale down a non-critical Deployment (e.g. cart-service) temporarily.
  - Or add another node to the cluster (requires Terraform/infra changes).

- `FailedCreatePodSandBox` / `failed to assign an IP address`:
  - Check aws-node (CNI) logs: `kubectl -n kube-system logs daemonset/aws-node` or `kubectl -n kube-system get pods -l k8s-app=aws-node`.

- Grafana shows "Cannot save provisioned dashboard" when POSTing: provisioned dashboards are backed by ConfigMaps; update the ConfigMap and restart Grafana or let provisioning pick it up.

- Port-forward `unexpected EOF`:
  - Run the port-forward in the foreground in a separate terminal (sometimes background/nohup loses the websocket upgrade). Keep the terminal open.
  - Use `kubectl -n <ns> port-forward svc/<svc> <local>:<remote>` rather than pod, if possible.

## 8) Optional: nginx reverse-proxy manifest (quick example)

If you prefer not to edit `/etc/hosts` or run many port-forwards, deploy this small nginx that proxies `http://<proxy-host>/` to the frontend and `/api/*` to backend services. Deploy it to `ecommerce` and expose via LoadBalancer or port-forward.

```yaml
# ecommerce/nginx-proxy.yaml (optional)
apiVersion: v1
kind: ConfigMap
metadata:
  name: nginx-conf
  namespace: ecommerce
data:
  default.conf: |
    server {
      listen 80;
      location / {
        proxy_pass http://frontend:3000;
      }
      location /api/user/ {
        proxy_pass http://user-service:3001/;
      }
      location /api/product/ {
        proxy_pass http://product-service:3002/;
      }
      location /api/cart/ {
        proxy_pass http://cart-service:3003/;
      }
    }
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: nginx-proxy
  namespace: ecommerce
spec:
  replicas: 1
  selector:
    matchLabels:
      app: nginx-proxy
  template:
    metadata:
      labels:
        app: nginx-proxy
    spec:
      containers:
      - name: nginx
        image: nginx:stable
        volumeMounts:
        - name: nginx-conf
          mountPath: /etc/nginx/conf.d
      volumes:
      - name: nginx-conf
        configMap:
          name: nginx-conf
---
apiVersion: v1
kind: Service
metadata:
  name: nginx-proxy
  namespace: ecommerce
spec:
  type: LoadBalancer
  selector:
    app: nginx-proxy
  ports:
  - port: 80
    targetPort: 80
```

Deploy the above and then either port-forward the `nginx-proxy` svc or use its LB hostname.

## 9) Useful commands reference

```zsh
# list pods
kubectl get pods -A -o wide

# describe a pod
kubectl -n monitoring describe pod <pod-name>

# tail grafana logs
kubectl -n monitoring logs deploy/grafana --tail=200 -f

# create grafana datasource alias if dashboard expects uid "prometheus"
curl -sS -u admin:admin123 -X POST 'http://127.0.0.1:3000/api/datasources' -H 'Content-Type: application/json' -d '{"name":"Prometheus-proxy-alias","type":"prometheus","url":"http://prometheus:9090","access":"proxy","uid":"prometheus"}'
```

## 10) Summary checklist
- [ ] Configure AWS creds & kubeconfig
- [ ] Verify pods in `monitoring` and `ecommerce`
- [ ] Port-forward Grafana & Prometheus locally
- [ ] Access Grafana at http://127.0.0.1:3000 (admin/admin123)
- [ ] Access Prometheus at http://127.0.0.1:9090
- [ ] Access Frontend via ELB hostname or local port-forward + backend port-forwards

---
If you want, I can also create a short script to start the recommended background port-forwards and save PIDs/logs for you. Tell me if you'd like that script and I will add it to the repo (`scripts/start-portforwards.sh`).
