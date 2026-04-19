# Step-by-step setup

## 0. Prerequisites

- AWS account with admin access for the initial bootstrap
- `awscli` v2, `terraform >= 1.6` (or `tofu`), `docker`, `gh`, `jq`
- Domain managed by Route 53 (or wherever) + ACM cert in the region
- GitHub repo forked from this template

## 1. Bootstrap remote state (once per account)

```bash
cd infra/bootstrap
terraform init
terraform apply -auto-approve \
  -var="project=accelerator" \
  -var="region=eu-west-1"

terraform output
# state_bucket = "accelerator-tfstate"
# lock_table   = "accelerator-tflock"
```

## 2. Create IAM OIDC role for GitHub Actions

Two roles (least privilege):

- `AWS_CI_ROLE_ARN` — push to ECR only
- `AWS_TF_ROLE_ARN` — Terraform apply per env
- `AWS_DEPLOY_ROLE_ARN` — create CodeDeploy deployments

Use the official
[aws-actions/configure-aws-credentials](https://github.com/aws-actions/configure-aws-credentials)
README trust policy. Scope the trust by `sub` to
`repo:ORG/REPO:ref:refs/heads/main` for deploys; allow `pull_request`
for CI.

## 3. Configure GitHub secrets

| Secret                  | Used in          |
|-------------------------|------------------|
| `AWS_CI_ROLE_ARN`       | CI build-push    |
| `AWS_TF_ROLE_ARN`       | CD terraform     |
| `AWS_DEPLOY_ROLE_ARN`   | CD deploy        |
| `TF_STATE_BUCKET`       | CD terraform     |
| `TF_LOCK_TABLE`         | CD terraform     |
| `SIM_AI_TOKEN`          | CI job 8 (PRs)   |
| `GH_WRITE_TOKEN`        | CI job 7 (push)  |

Configure **GitHub Environments** `dev`, `staging`, `prod`. Add a
required reviewer on `prod`.

## 4. Deploy dev

```bash
cd infra/envs/dev
cp example.tfvars dev.tfvars
# edit ACM arn + emails

terraform init \
  -backend-config="bucket=accelerator-tfstate" \
  -backend-config="key=dev/terraform.tfstate" \
  -backend-config="region=eu-west-1" \
  -backend-config="dynamodb_table=accelerator-tflock"

terraform apply -var-file=dev.tfvars
```

Seed the first image so the ECS task can start:

```bash
aws ecr get-login-password | docker login --username AWS --password-stdin <acct>.dkr.ecr.eu-west-1.amazonaws.com
docker build -t <acct>.dkr.ecr.eu-west-1.amazonaws.com/accelerator-dev/api:bootstrap app/
docker push       <acct>.dkr.ecr.eu-west-1.amazonaws.com/accelerator-dev/api:bootstrap
```

Verify:

```bash
curl https://$(terraform output -raw alb_dns_name)/healthz
```

## 5. Wire CI/CD

```bash
# Copy workflows to .github/workflows at repo root
mkdir -p .github/workflows
cp cicd/.github/workflows/*.yml .github/workflows/

git add .
git commit -m "feat: bootstrap accelerator"
git push origin main
```

On push, CI runs the 8 DevSecOps jobs → CD runs Terraform → CodeDeploy
rolls out Blue-Green.

## 6. Promote to staging / prod

```bash
cd infra/envs/staging && terraform init ... && terraform apply
cd infra/envs/prod    && terraform init ... && terraform apply
```

Then trigger deploy via `workflow_dispatch` picking the image tag that
was validated in the lower env.
