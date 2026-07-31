#!/usr/bin/env bash
# Register the private helm repo in ArgoCD via AWS SSM (for GitHub Actions / no SSH).
# Usage: INSTANCE_ID=i-xxx HELM_REPO_PAT=ghp_xxx ./ssm-register-helm-repo.sh
set -euo pipefail

INSTANCE_ID="${INSTANCE_ID:?Set INSTANCE_ID (terraform output instance_id)}"
HELM_REPO_PAT="${HELM_REPO_PAT:?Set HELM_REPO_PAT (PAT with read access to helm repo)}"
HELM_REPO_URL="${HELM_REPO_URL:-https://github.com/DOAN2-UQT-KN/helm.git}"
AWS_REGION="${AWS_REGION:-ap-southeast-1}"
SSM_WAIT_SECONDS="${SSM_WAIT_SECONDS:-360}"
BOOTSTRAP_WAIT_SECONDS="${BOOTSTRAP_WAIT_SECONDS:-1200}"

export AWS_REGION

run_ssm() {
  local params
  params=$(jq -n --argjson cmds "$(printf '%s\n' "$@" | jq -R . | jq -s .)" '{commands: $cmds}')
  local cmd_id status
  cmd_id=$(aws ssm send-command \
    --instance-ids "$INSTANCE_ID" \
    --document-name "AWS-RunShellScript" \
    --parameters "$params" \
    --query "Command.CommandId" \
    --output text)
  aws ssm wait command-executed --command-id "$cmd_id" --instance-id "$INSTANCE_ID" || true
  status=$(aws ssm get-command-invocation \
    --command-id "$cmd_id" \
    --instance-id "$INSTANCE_ID" \
    --query "Status" \
    --output text)
  if [[ "$status" != "Success" ]]; then
    aws ssm get-command-invocation \
      --command-id "$cmd_id" \
      --instance-id "$INSTANCE_ID" \
      --query "[StandardOutputContent, StandardErrorContent]" \
      --output text >&2 || true
    return 1
  fi
  return 0
}

echo "Waiting for SSM agent on $INSTANCE_ID (up to ${SSM_WAIT_SECONDS}s)..."
status=""
deadline=$((SECONDS + SSM_WAIT_SECONDS))
while (( SECONDS < deadline )); do
  status=$(aws ssm describe-instance-information \
    --filters "Key=InstanceIds,Values=$INSTANCE_ID" \
    --query "InstanceInformationList[0].PingStatus" \
    --output text 2>/dev/null || true)
  if [[ "$status" == "Online" ]]; then
    echo "SSM agent online."
    break
  fi
  sleep 10
done

if [[ "$status" != "Online" ]]; then
  echo "SSM agent not online on $INSTANCE_ID. Ensure EC2 has IAM profile for SSM." >&2
  exit 1
fi

echo "Waiting for cloud-init bootstrap (up to ${BOOTSTRAP_WAIT_SECONDS}s)..."
deadline=$((SECONDS + BOOTSTRAP_WAIT_SECONDS))
while (( SECONDS < deadline )); do
  if run_ssm "grep -q 'Bootstrap complete' /var/log/ecolink-bootstrap.log"; then
    echo "Bootstrap complete."
    break
  fi
  echo "Bootstrap not ready yet..."
  sleep 15
done

if ! run_ssm "grep -q 'Bootstrap complete' /var/log/ecolink-bootstrap.log"; then
  echo "Timed out waiting for bootstrap on $INSTANCE_ID" >&2
  exit 1
fi

echo "Registering helm repo in ArgoCD..."
register_params=$(jq -n \
  --arg url "$HELM_REPO_URL" \
  --arg pat "$HELM_REPO_PAT" \
  '{commands: [
    "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml",
    ("kubectl create secret generic repo-helm -n argocd --from-literal=type=git --from-literal=url=" + $url + " --from-literal=username=git --from-literal=password=" + $pat + " --dry-run=client -o yaml | kubectl apply -f -"),
    "kubectl label secret repo-helm -n argocd argocd.argoproj.io/secret-type=repository --overwrite",
    "kubectl -n argocd get applications -o name 2>/dev/null | while read -r app; do kubectl -n argocd annotate \"$app\" argocd.argoproj.io/refresh=hard --overwrite >/dev/null; done",
    "echo Helm repo credential applied."
  ]}')

cmd_id=$(aws ssm send-command \
  --instance-ids "$INSTANCE_ID" \
  --document-name "AWS-RunShellScript" \
  --parameters "$register_params" \
  --query "Command.CommandId" \
  --output text)
aws ssm wait command-executed --command-id "$cmd_id" --instance-id "$INSTANCE_ID"
status=$(aws ssm get-command-invocation \
  --command-id "$cmd_id" \
  --instance-id "$INSTANCE_ID" \
  --query "Status" \
  --output text)
if [[ "$status" != "Success" ]]; then
  aws ssm get-command-invocation \
    --command-id "$cmd_id" \
    --instance-id "$INSTANCE_ID" \
    --query "[StandardOutputContent, StandardErrorContent]" \
    --output text >&2
  exit 1
fi

echo "Done."
