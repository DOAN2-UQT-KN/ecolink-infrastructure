# Production secrets & values checklist

Before treating the AWS k3s node as live production, rotate these. Defaults in Helm charts are committed placeholders — replace via ArgoCD `valuesObject` (or Sealed Secrets / External Secrets later).

## Must rotate / set

| Area | Where | Notes |
|------|--------|------|
| Postgres password | `postgres-postgis` + all service `database.password` | Keep in sync; service values are **URL-encoded** for `DATABASE_URL` |
| JWT secret | `identity-service` (and any consumer) | Chart default is a placeholder |
| Internal API keys | identity / incident / reward / notification / ai | Must match between callers |
| OpenAI (or AI provider) | `ai-service` | Required for AI features |
| SMTP | `notification-service` `smtp.*` | Chart has no default SMTP block — set host/user/pass or email fails |
| Facebook tokens | incident / related charts | If Facebook features are used |

## Already applied for AWS single-node cutover

- Services DB host → `postgres-postgis:5432` (in-cluster)
- Postgres `tcpIngress` → **disabled** (no public 5433; Terraform SG also omits 5433)
- Postgres resources bumped for `t3.xlarge`
- Frontend `autoscaling.enabled: false` (no HPA template in chart)
- Frontend resources bumped slightly

## ArgoCD — private `helm` repo (GitHub PAT)

Repo [`DOAN2-UQT-KN/helm`](https://github.com/DOAN2-UQT-KN/helm) is private. ArgoCD needs a **repository credential** on the cluster — **never commit the PAT to git**.

**GitHub Actions (recommended):** set repository secret `HELM_REPO_PAT` — the Apply workflow registers the repo via SSM after bootstrap.

Manual on the EC2 node (or with `KUBECONFIG` pointing at k3s):

```bash
chmod +x infra/scripts/argocd-add-helm-repo.sh
export HELM_REPO_PAT='ghp_your_token_here'
sudo -E KUBECONFIG=/etc/rancher/k3s/k3s.yaml ./infra/scripts/argocd-add-helm-repo.sh
```

Or one-shot `kubectl`:

```bash
export KUBECONFIG=/etc/rancher/k3s/k3s.yaml
export HELM_REPO_PAT='ghp_your_token_here'

kubectl create secret generic repo-helm -n argocd \
  --from-literal=type=git \
  --from-literal=url=https://github.com/DOAN2-UQT-KN/helm.git \
  --from-literal=username=git \
  --from-literal=password="$HELM_REPO_PAT" \
  --dry-run=client -o yaml | kubectl apply -f -

kubectl label secret repo-helm -n argocd \
  argocd.argoproj.io/secret-type=repository --overwrite
```

Then refresh/sync apps in ArgoCD UI, or:

```bash
kubectl -n argocd get applications -o name | xargs -I{} \
  kubectl -n argocd annotate {} argocd.argoproj.io/refresh=hard --overwrite
```

PAT scope: **read access to `helm` repo** (classic: `repo`; fine-grained: Contents read).

## Do not expose

- Port **5433** / Postgres to the internet
- ArgoCD admin password — change after first login (`argocd account update-password`)
- GitHub PAT in chat, git, or Terraform user-data — rotate if leaked
