# Ecolink infra (Terraform + EC2 + k3s)

Provisions a **single-node production** stack on AWS:

1. EC2 (`t3a.large` by default — 2 vCPU / 8 GB) + **Elastic IP** + data EBS  
2. **k3s** (Traefik included)  
3. **cert-manager** + `ClusterIssuer` `letsencrypt-prod`  
4. **ArgoCD** + app-of-apps from [`ecolink-argocd`](https://github.com/DOAN2-UQT-KN/ecolink-argocd)  

Apps (FE/BE/Postgres/LocalStack) continue to deploy via existing Helm charts + ArgoCD — not from this repo.

Domain `ecolink.id.vn` is registered at **Vietnix**, but DNS is hosted in **Route 53**: the zone lives in [`dns/`](dns/) (created once, never destroyed) and the A records are managed by the main stack, so every apply points DNS at the new EIP automatically.

## Prerequisites

- AWS account + credentials (`AWS_PROFILE` or env keys)
- Terraform `>= 1.10` (S3 native state lock)
- An EC2 **key pair** in the target region
- **S3 state bucket** — run [`bootstrap/`](bootstrap/) once before the main stack
- GitHub repos reachable: `ecolink-argocd`, `helm` (public or ArgoCD credentials configured later)

## Remote state (run once)

```bash
cd bootstrap
terraform init && terraform apply
terraform output state_bucket_name
```

Then enable S3 backend in `versions.tf` and:

```bash
cd ..
cp backend.hcl.example backend.hcl   # fill bucket name from bootstrap output
terraform init -backend-config=backend.hcl
```

See [bootstrap/README.md](bootstrap/README.md).

## Quick start

```bash
cd infra
cp terraform.tfvars.example terraform.tfvars
# Edit: ssh_key_name, ssh_allowed_cidr (your IP/32), letsencrypt_email

terraform init
terraform plan
terraform apply
```

Outputs:

```bash
terraform output elastic_ip
terraform output ssh_command
terraform output bootstrap_log
```

Bootstrap runs via cloud-init (~5–15 minutes). Check progress:

```bash
ssh -i ~/.ssh/<key>.pem ubuntu@$(terraform output -raw elastic_ip)
sudo tail -f /var/log/ecolink-bootstrap.log
```

ArgoCD initial admin password is printed at the end of that log (also in secret `argocd-initial-admin-secret`).

## Private Helm repo (required for app sync)

If [`helm`](https://github.com/DOAN2-UQT-KN/helm) is private, register a GitHub PAT on the cluster **once** (see [manifests/secrets-checklist.md](manifests/secrets-checklist.md)):

```bash
ssh -i ~/.ssh/<key>.pem ubuntu@$(terraform output -raw elastic_ip)
export HELM_REPO_PAT='ghp_...'
sudo -E bash /path/to/infra/scripts/argocd-add-helm-repo.sh
```

Child ArgoCD apps should move from `Sync Unknown` / `revision must be resolved` to **Synced** after a refresh in the UI.


## DNS (Route 53)

One-time setup:

1. Create the hosted zone — GitHub → Actions → **Terraform DNS (Route 53 zone)**, or locally:
   ```bash
   cd dns
   terraform init -backend-config="bucket=<TF_STATE_BUCKET>" -backend-config="region=ap-southeast-1"
   terraform apply
   terraform output name_servers
   ```
2. In the Vietnix portal → domain `ecolink.id.vn` → **Nameservers**, replace `ns*.vietnix.net` with the 4 Route 53 name servers. `.vn` delegation can take a few hours; check with `dig +short NS ecolink.id.vn`.

After that, the main stack ([`dns.tf`](dns.tf)) creates these records pointing at the EIP on every apply (TTL 300):

| Name | Type | Value |
|------|------|--------|
| `@` | A | `<elastic_ip>` |
| `api` | A | `<elastic_ip>` |
| `argocd` | A | `<elastic_ip>` |

The zone must exist before the main stack is applied (it is looked up with `data "aws_route53_zone"`).

Do **not** publish a public `db` record. Wait for DNS to resolve to the EIP, then cert-manager can issue Let's Encrypt certs (HTTP-01 on ports 80/443).

A destroy + apply gets a new EIP; Route 53 records follow it automatically. The hosted zone costs ~$0.50/month and is kept across destroys. Idle or attached EIP costs ~$0.005/hour (Free Tier: 750h public IPv4 while attached to EC2 in first 12 months).

## Smoke test

```bash
# On the node
export KUBECONFIG=/etc/rancher/k3s/k3s.yaml
kubectl get nodes
kubectl -n cert-manager get pods
kubectl -n argocd get applications
kubectl -n ecolink get pods

# From your laptop (after DNS)
dig +short ecolink.id.vn
dig +short api.ecolink.id.vn
curl -I https://ecolink.id.vn
curl -I https://api.ecolink.id.vn
curl -I https://argocd.ecolink.id.vn
```

Expect: node Ready, ArgoCD apps Synced/Healthy, certificates Issued, FE + API HTTPS 200.

## Security group

Open: **22** (your CIDR), **80**, **443**.  
Not open: **5433** (Postgres in-cluster only).

## Related repos

| Repo | Role |
|------|------|
| **this (`infra`)** | AWS + k3s + ArgoCD bootstrap |
| `ecolink-argocd` | Application YAMLs / image tags |
| `helm` | Charts |
| `DA2-backend` / `ecolink-client` | App source + CI → Docker Hub |

See [manifests/secrets-checklist.md](manifests/secrets-checklist.md) before go-live.

## Destroy

```bash
terraform destroy
```

This releases the EIP and deletes the A records; the Route 53 zone in `dns/` is kept (`prevent_destroy`), so the next apply restores DNS without touching Vietnix.

## GitHub Actions (manual deploy / destroy)

Two workflows in [`.github/workflows/`](.github/workflows/) — both **workflow_dispatch** (bấm Run workflow trên GitHub):

| Workflow | Action |
|----------|--------|
| **Terraform Apply (Deploy)** | `terraform plan` → `apply` → register ArgoCD `helm` repo (SSM + `HELM_REPO_PAT`) |
| **Terraform Destroy** | Nhập `destroy` để xác nhận → `terraform destroy` |

Both use the `production` environment — nên bật **required reviewers** cho Destroy trong repo Settings → Environments.

### Repository secrets (Settings → Secrets → Actions)

| Secret | Example |
|--------|---------|
| `AWS_ACCESS_KEY_ID` | IAM user / role key |
| `AWS_SECRET_ACCESS_KEY` | |
| `TF_STATE_BUCKET` | `ecolink-tfstate-123456789012` (from bootstrap output) |
| `TF_SSH_KEY_NAME` | EC2 key pair name |
| `TF_SSH_ALLOWED_CIDR` | `203.0.113.10/32` |
| `TF_LETSENCRYPT_EMAIL` | `ops@example.com` |
| `HELM_REPO_PAT` | PAT read repo [`helm`](https://github.com/DOAN2-UQT-KN/helm) — ArgoCD pull charts |

IAM user for CI also needs **Route 53** (`route53:ListHostedZones`, `route53:GetHostedZone`, `route53:ChangeResourceRecordSets`, `route53:ListResourceRecordSets`, `route53:GetChange`, plus `route53:CreateHostedZone` for the DNS workflow) and **SSM**: `ssm:SendCommand`, `ssm:GetCommandInvocation`, `ssm:DescribeInstanceInformation` (EC2 has `AmazonSSMManagedInstanceCore`).

The **Terraform Training (Fargate job)** workflow ([`training/`](training/)) also needs `ecs:*`, `logs:*`, `ec2:ModifyInstanceMetadataOptions` and, on `role/ecolink-*`, `iam:PutRolePolicy`, `iam:GetRolePolicy`, `iam:DeleteRolePolicy`, plus `iam:CreateServiceLinkedRole` for the first ECS cluster. If the EC2 node is ever recreated, run it again with **apply** on: the metadata hop limit belongs to the instance.

### Repository variables (optional)

| Variable | Default |
|----------|---------|
| `AWS_REGION` | `ap-southeast-1` |
| `TF_STATE_KEY` | `prod/ec2-k3s/terraform.tfstate` |
| `ARGOCD_REPO_URL` | `https://github.com/DOAN2-UQT-KN/ecolink-argocd.git` |
| `ARGOCD_REPO_REVISION` | `main` |
| `ARGOCD_HOST` | `argocd.ecolink.id.vn` |
| `HELM_REPO_URL` | `https://github.com/DOAN2-UQT-KN/helm.git` |

Bootstrap S3 bucket vẫn chạy **một lần local** ([`bootstrap/`](bootstrap/)) trước khi dùng CI.

Apply workflow chờ cloud-init (~5–15 ph) rồi chạy [`scripts/ssm-register-helm-repo.sh`](scripts/ssm-register-helm-repo.sh) — không cần SSH tay. Manual fallback: [`scripts/argocd-add-helm-repo.sh`](scripts/argocd-add-helm-repo.sh).

### Test 1-click deploy

1. Bootstrap done → `terraform output -raw state_bucket_name` → secret **`TF_STATE_BUCKET`**
2. All 7 secrets set (org or repo; private repo needs repo secrets or org access)
3. GitHub → Actions → **Terraform Apply (Deploy)** → Run workflow
4. Job summary shows **elastic_ip** + **dns_records** (DNS already updated) → wait bootstrap + ArgoCD sync

**Do not commit:** `terraform.tfvars`, `backend.hcl`, `*.tfstate`, `.terraform/` (local only).
