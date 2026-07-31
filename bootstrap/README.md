# Terraform state bootstrap

Creates the **S3 bucket** used by the main [`infra/`](../) stack for remote state.

Uses **local state** in this folder only (chicken-and-egg: the bucket cannot store its own bootstrap state).

## What it creates

- S3 bucket (name: `ecolink-tfstate-<account_id>` by default)
- Versioning (required for S3 native lock / `use_lockfile`)
- SSE-S3 encryption
- Block all public access
- `prevent_destroy` on the bucket

No DynamoDB — main stack uses Terraform **≥ 1.10** with `use_lockfile = true`.

## One-time setup

```bash
cd infra/bootstrap
cp terraform.tfvars.example terraform.tfvars   # optional edits

export AWS_PROFILE=your-profile                # or AWS_ACCESS_KEY_ID / SECRET

terraform init
terraform plan
terraform apply
```

Copy outputs:

```bash
terraform output state_bucket_name
terraform output -raw backend_config_hcl
```

## Wire up the main stack

1. Create `infra/backend.hcl` from the `backend_config_hcl` output (see [`../backend.hcl.example`](../backend.hcl.example)).
2. From `infra/` (main stack already has `backend "s3"` + `use_lockfile` in `versions.tf`):

```bash
terraform init -backend-config=backend.hcl
# If migrating from local state:
# terraform init -backend-config=backend.hcl -migrate-state
```

4. For GitHub Actions, set repository secret **`TF_STATE_BUCKET`** to the bucket name.

Requires Terraform **≥ 1.10** on your machine and in CI.

## Destroy

**Avoid** destroying this bucket while the main stack still uses it.

```bash
# Only if you have migrated or deleted all state / emptied bucket
terraform destroy
```

`prevent_destroy` will block destroy by default — remove the lifecycle block only if you are sure.
