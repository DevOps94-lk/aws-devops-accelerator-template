# aws-devops-accelerator-template

Production-ready, reusable DevOps template for deploying containerized
applications on **AWS ECS Fargate** with **Blue-Green** deployments,
**Terraform/OpenTofu** infrastructure, a **GitHub Actions DevSecOps**
pipeline, and an end-to-end **Prometheus / Grafana / Loki** observability
stack.

> Opinionated. Batteries-included. Safe to clone, rename, and ship.

---

## 1. Architecture

```
                     ┌────────────────────────┐
   Internet ──►  ACM │   Application LB       │  (HTTPS 443)
                     │   - Listener 443       │
                     │   - TG Blue / TG Green │
                     └──────────┬─────────────┘
                                │
                ┌───────────────┴────────────────┐
                │        ECS Cluster (Fargate)   │
                │  ┌──────────┐    ┌──────────┐  │
                │  │ Svc Blue │    │ Svc Green│  │   CodeDeploy
                │  └──────────┘    └──────────┘  │   shifts 10/25/50/100%
                └───────────────┬────────────────┘
                                │
              ┌─────────────────┼──────────────────┐
              │                 │                  │
        ┌─────▼─────┐     ┌─────▼─────┐     ┌──────▼──────┐
        │ RDS (Pg)  │     │ Secrets   │     │ CloudWatch  │
        │ Multi-AZ  │     │ Manager   │     │ Logs/Metrics│
        └───────────┘     └───────────┘     └──────┬──────┘
                                                   │
                                   ┌───────────────▼───────────────┐
                                   │ ECS on EC2 (monitoring)        │
                                   │ Prometheus + Grafana + Loki    │
                                   └────────────────────────────────┘
```

**Network layout**

| Subnet tier | Purpose                                | Egress              |
|-------------|----------------------------------------|---------------------|
| Public      | ALB, NAT Gateways                      | IGW                 |
| Private-App | ECS Fargate tasks                      | NAT Gateway         |
| Private-Data| RDS, ElastiCache                       | None                |

**Why these choices**

- **ECS Fargate** over EKS: no control-plane to operate, no node patching,
  lower fixed cost for small/medium workloads. Move to EKS when you need
  custom schedulers, DaemonSets across many teams, or heavy stateful work.
- **ALB + CodeDeploy Blue-Green** over rolling: deterministic rollback,
  real traffic-shift validation, CloudWatch alarm-gated promotions.
- **Terraform** with remote state (S3 + DynamoDB lock): industry default,
  easy to wrap with OpenTofu if licensing is a concern.
- **Prometheus / Grafana / Loki** over CloudWatch-only: portable across
  clouds, Grafana dashboards travel with the code, cheaper at scale.
- **Private subnets for tasks + RDS**: nothing application-level is
  reachable from the internet except through the ALB.

---

## 2. Repository layout

```
aws-devops-accelerator-template/
├── README.md
├── docs/
│   ├── architecture.md
│   ├── setup.md
│   ├── security.md
│   ├── production-checklist.md
│   └── research-findings.md     # sourced best-practice notes
├── infra/
│   ├── bootstrap/                # S3 + DynamoDB for remote state
│   ├── modules/
│   │   ├── vpc/
│   │   ├── alb/
│   │   ├── ecr/
│   │   ├── ecs-fargate/
│   │   ├── codedeploy-bluegreen/
│   │   ├── rds/
│   │   ├── iam/
│   │   └── monitoring/
│   └── envs/
│       ├── dev/
│       ├── staging/
│       └── prod/
├── app/                          # Sample Node.js service
│   ├── src/
│   ├── Dockerfile
│   └── package.json
├── cicd/
│   └── .github/workflows/
│       ├── ci-devsecops.yml
│       └── cd-deploy.yml
├── deploy/                       # CodeDeploy assets
│   ├── appspec.yaml
│   └── taskdef.tmpl.json
└── monitoring/
    ├── prometheus/
    ├── grafana/
    └── loki/
```

---

## 3. Quick start

```bash
# 0. Pre-reqs: awscli v2, terraform >=1.6 (or tofu >=1.6), docker, gh

# 1. Bootstrap remote state (once per account)
cd infra/bootstrap
terraform init && terraform apply

# 2. Deploy dev environment
cd ../envs/dev
terraform init \
  -backend-config="bucket=<state-bucket>" \
  -backend-config="key=dev/terraform.tfstate" \
  -backend-config="region=eu-west-1" \
  -backend-config="dynamodb_table=<lock-table>"
terraform apply

# 3. Push application → CI/CD takes over
git push origin main
```

Detailed steps are in [docs/setup.md](docs/setup.md).

---

## 4. CI/CD DevSecOps pipeline

Jobs defined in [cicd/.github/workflows/ci-devsecops.yml](cicd/.github/workflows/ci-devsecops.yml):

| # | Job                 | Tool             | Trigger      |
|---|---------------------|------------------|--------------|
| 1 | Lint Code           | eslint / ruff    | push + PR    |
| 2 | Dockerfile Lint     | hadolint         | push + PR    |
| 3 | Dependency Audit    | npm audit / osv  | push + PR    |
| 4 | IaC Security Scan   | checkov          | push + PR    |
| 5 | Build & Push Image  | docker buildx    | push + PR    |
| 6 | Image Scan          | trivy            | push + PR    |
| 7 | Update K8s Manifest | yq               | push only    |
| 8 | AI Security Scan    | sim.ai           | PR only      |

Ordering: `(1 ‖ 2) → (3 ‖ 4) → 5 → 6 → 7`; job 8 runs on PRs in parallel
with the rest.

Deployment ([cicd/.github/workflows/cd-deploy.yml](cicd/.github/workflows/cd-deploy.yml)):

`terraform plan` → **manual approval for prod** → `terraform apply` →
`aws deploy create-deployment` (Blue-Green) → CloudWatch alarm gate →
automatic rollback on failure.

---

## 5. Production readiness

See [docs/production-checklist.md](docs/production-checklist.md) — covers
scalability, reliability, observability, security, and cost.
