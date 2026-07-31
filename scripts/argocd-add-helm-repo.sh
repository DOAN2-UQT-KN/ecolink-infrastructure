#!/usr/bin/env bash
# Register the private helm.git repo in ArgoCD (run on EC2 or anywhere with cluster access).
# Usage: HELM_REPO_PAT=ghp_xxx ./argocd-add-helm-repo.sh
set -euo pipefail

HELM_REPO_URL="${HELM_REPO_URL:-https://github.com/DOAN2-UQT-KN/helm.git}"
SECRET_NAME="${SECRET_NAME:-repo-helm}"
NAMESPACE="${NAMESPACE:-argocd}"
GITHUB_USER="${GITHUB_USER:-git}"

if [[ -z "${HELM_REPO_PAT:-}" ]]; then
  echo "Set HELM_REPO_PAT (fine-grained or classic PAT with repo read)." >&2
  exit 1
fi

export KUBECONFIG="${KUBECONFIG:-/etc/rancher/k3s/k3s.yaml}"

kubectl create secret generic "$SECRET_NAME" \
  -n "$NAMESPACE" \
  --from-literal=type=git \
  --from-literal=url="$HELM_REPO_URL" \
  --from-literal=username="$GITHUB_USER" \
  --from-literal=password="$HELM_REPO_PAT" \
  --dry-run=client -o yaml | kubectl apply -f -

kubectl label secret "$SECRET_NAME" -n "$NAMESPACE" \
  argocd.argoproj.io/secret-type=repository \
  --overwrite

echo "Repository secret $SECRET_NAME applied. Refreshing ArgoCD applications..."
kubectl -n "$NAMESPACE" get applications -o name 2>/dev/null | while read -r app; do
  kubectl -n "$NAMESPACE" annotate "$app" argocd.argoproj.io/refresh=hard --overwrite >/dev/null
done

echo "Done. Open ArgoCD UI → Sync child apps (or: kubectl -n argocd get applications)."
