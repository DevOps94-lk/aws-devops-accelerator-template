# Architecture

## Components

| Layer       | Service                | Purpose                                 |
|-------------|------------------------|-----------------------------------------|
| Network     | VPC, 3 subnet tiers    | Isolation; public / app / data          |
| Edge        | ALB + ACM              | TLS termination, HTTP→HTTPS redirect    |
| Compute     | ECS Fargate            | Stateless workloads, no node ops        |
| Registry    | ECR (immutable tags)   | Image storage + scan on push            |
| Deploy      | CodeDeploy Blue-Green  | Traffic-shift with alarm gates          |
| Data        | RDS Postgres Multi-AZ  | Managed relational DB                   |
| Secrets     | Secrets Manager        | DB creds, 3rd-party API keys            |
| Observ.     | CloudWatch + Prom/Graf | Metrics, logs, alarms, dashboards       |
| CI/CD       | GitHub Actions + OIDC  | Build, scan, deploy — no static keys    |

## Request flow

1. Client → Route 53 → ALB (443, ACM cert).
2. ALB listener forwards to the **active** target group (blue or green).
3. Target group health-checks tasks on `/healthz` every 15s.
4. ECS Fargate tasks run in private-app subnets; NAT for egress only.
5. Task connects to RDS in private-data subnets (no internet route).
6. Logs → CloudWatch Logs / Loki; metrics → Prometheus via `/metrics`.

## Blue-Green deploy flow

1. CI builds image, pushes `:<sha>` to ECR.
2. CD renders `taskdef.json`, registers new task definition revision.
3. CD calls `aws deploy create-deployment` with the new TD ARN.
4. CodeDeploy creates a **green** task set, registers to the green TG.
5. ALB rule starts shifting a configurable % of traffic to green.
6. CloudWatch alarms (5xx, p95, CPU) watched throughout.
7. On success: blue is drained after `termination_wait_minutes`.
8. On failure or alarm breach: CodeDeploy rolls traffic back to blue
   and terminates green. No manual intervention required.

## Trade-offs we made

- **ECS vs EKS** — chose ECS for operational simplicity. Revisit if you
  need multi-team namespaces, DaemonSets, or OSS-operator ecosystems.
- **CodeDeploy vs ECS rolling** — CodeDeploy adds complexity but gives
  deterministic rollback and alarm-based halting.
- **CodeDeploy vs ECS native Blue/Green** — ECS shipped native
  blue/green in Sept 2025. It's the future, but as of early 2026 it
  only supports all-at-once traffic shifts. For canary/linear on prod,
  stay on CodeDeploy; revisit when ECS native adds weighted shifts.
- **Prometheus vs CloudWatch-only** — Prometheus for app metrics
  (portable, rich querying); CloudWatch for infra metrics + alarm
  wiring into CodeDeploy.
- **Terraform vs CDK** — Terraform wins on team portability and
  reviewability; CDK wins if you need deep language integration.
