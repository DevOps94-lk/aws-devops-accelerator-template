# Research findings

Notes from official docs, engineering blogs, and re:Post/Reddit threads
that shaped this template. Each section lists the takeaway, how it
shows up in the template, and the source.

---

## 1. ECS Fargate

**Key takeaways**

- Fargate requires `awsvpc` network mode — nothing else is available.
  Each task gets its own ENI, so security groups apply per task.
- Network bandwidth scales with vCPU; big CPU = fast image pull.
- Fargate platform version **1.3 is deprecated March 16, 2026**.
  Always use `LATEST` or pin to `1.4.0+`.
- Right-size from **Container Insights** metrics; don't pick CPU/memory
  from a whiteboard. Start small, measure, scale.
- Ephemeral storage defaults to 20 GiB (max 200 GiB). If you use
  FireLens buffering or cache large files, raise it.
- Consider **Graviton (`ARM64`)** for ~40% price-performance if your
  base image supports it.

**Applied in template**

- `platform_version = "LATEST"` in the ECS service.
- `cpu_architecture` is a variable defaulting to `X86_64`; flip to
  `ARM64` per env.
- Container Insights enabled on the cluster.
- `image_tag_mutability = "IMMUTABLE"` and lifecycle rules on ECR.

**Sources**

- [Choosing Fargate task sizes](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/fargate-task-size-best-practice.html)
- [ECS task size best practices](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/capacity-tasksize.html)
- [ECS network security best practices](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/security-network.html)

---

## 2. CodeDeploy Blue-Green — common pitfalls

**Key takeaways**

- **DB schema is the #1 footgun.** Rolling back in 60s can't save you
  if blue depends on a column you already dropped. Use **expand →
  migrate → contract**, with a 24–72h safety window between expand and
  contract.
- **Terraform drift**: CodeDeploy rewrites listener default actions and
  service task definitions during a deploy. Without `ignore_changes`,
  Terraform fights every deployment.
- Rollback only works until the blue task set is terminated. Set
  `termination_wait_time_in_minutes` generously for prod.
- Insufficient IAM permissions on the CodeDeploy service role is a
  frequent cause of deploys stuck in `InProgress`.
- ECS now has a **native Blue/Green** (GA Sept 2025). It supports
  ServiceConnect and listener-rule-level traffic shifting, but as of
  early 2026 only supports **all-at-once** — no canary/linear. For
  canary, stay on CodeDeploy.

**Applied in template**

- `ignore_changes` set on:
  - `aws_lb_listener.https.default_action`
  - `aws_ecs_service.this.task_definition`, `load_balancer`, `desired_count`
  - `aws_ecs_task_definition.this.container_definitions`
- Prod defaults to `ECSCanary10Percent5Minutes` + 15-min termination wait.
- Alarm-gated: 5xx, p95 latency, and service CPU — any breach rolls back.

**Sources**

- [Migrate CodeDeploy → ECS Blue/Green](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/migrate-codedeploy-to-ecs-bluegreen.html)
- [AWS containers blog: migrating CodeDeploy → ECS native](https://aws.amazon.com/blogs/containers/migrating-from-aws-codedeploy-to-amazon-ecs-for-blue-green-deployments/)
- [Blue/Green + DB migrations](https://www.braincuber.com/tutorial/how-to-manage-blue-green-deployments-aws-ecs-database-migrations)
- [Capital One Tech: CodeDeploy deep dive](https://medium.com/capital-one-tech/seamless-blue-green-deployment-using-aws-codedeploy-4c36c0bbeef4)

---

## 3. Connection draining & graceful shutdown

**Key takeaways**

- Default deregistration delay is 300s; the real-world default for
  typical HTTP APIs is **60s**.
- Rule of thumb: `deregistration_delay ≈ p95 latency + safety buffer`.
- ECS sends `SIGTERM`, then `SIGKILL` after `ECS_CONTAINER_STOP_TIMEOUT`
  (default 30s). **Your app must handle SIGTERM.**
- If the app doesn't close the listener and drain, users see RSTs on
  deploy — which shows up in monitoring as a 5xx spike.

**Applied in template**

- `deregistration_delay = 60` (updated from an overly aggressive 30).
- Sample app installs SIGTERM + SIGINT handlers, closes the HTTP server,
  then exits.
- Task stop timeout left at the 30s default.

**Sources**

- [ECS connection draining docs](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/load-balancer-connection-draining.html)
- [AWS containers blog: Graceful shutdowns with ECS](https://aws.amazon.com/blogs/containers/graceful-shutdowns-with-ecs/)
- [re:Post: ECS failing to remove task from TG](https://repost.aws/questions/QUSQzsMMTBSM6AjAwQLr1DYg/ecs-fails-to-remove-a-task-from-the-load-balancer-target-group)

---

## 4. Cost — NAT vs VPC endpoints

**Key takeaways**

- NAT Gateway pricing is hourly + **per-GB processed**. With Fargate,
  every image pull goes through NAT if you don't have endpoints — that
  bill compounds fast.
- For ECR-heavy workloads, **three endpoints** make a huge difference:
  - `com.amazonaws.<region>.s3` (Gateway, **free**)
  - `com.amazonaws.<region>.ecr.api` (Interface, ~$0.01/hr per AZ)
  - `com.amazonaws.<region>.ecr.dkr` (Interface, ~$0.01/hr per AZ)
- Break-even vs NAT: roughly a few hundred GB/month of image pulls.
- Dev usually wins with **single NAT + no interface endpoints**; prod
  usually wins with **per-AZ NAT + ECR/Logs/STS interface endpoints**.

**Applied in template**

- S3 gateway endpoint always on (free).
- `single_nat_gateway = true` in dev, `false` in staging/prod.
- ECR interface endpoints not wired in by default — documented as an
  opt-in because the cost calculus depends on image-pull volume.

**Sources**

- [Four Theorem: hidden costs of private ECS](https://fourtheorem.com/amazon-ecs-hidden-costs/)
- [re:Post: VPC endpoint vs NAT pricing](https://repost.aws/questions/QUmfyiKedjTd225PQS7MlHQQ/vpc-nat-gateway-vs-vpc-endpoint-pricing)
- [Dev.to: $800/mo lost to Fargate egress](https://dev.to/raphael_jambalos/secret-costs-of-ecs-fargate-4j3b)

---

## 5. Terraform structure & GitHub Actions OIDC

**Key takeaways**

- **Root module per environment** (`envs/dev`, `envs/staging`,
  `envs/prod`), sharing thin composition code. Beats workspace-based
  envs for change blast radius.
- Remote state on **S3 + DynamoDB lock** is still the default in 2026.
- Enforce `terraform fmt`, `validate`, `plan`, and **Checkov** in CI.
- Use **provider `default_tags`** so every resource inherits
  `Project`/`Environment`.
- **OIDC role trust policy must pin `sub`** to a specific
  repo + branch/environment; never wildcard it. Split roles by purpose
  (CI-push, TF-apply, deploy) so a compromised workflow can't pivot.

**Applied in template**

- `default_tags` set in each env's provider block.
- Three separate roles described: `AWS_CI_ROLE_ARN`, `AWS_TF_ROLE_ARN`,
  `AWS_DEPLOY_ROLE_ARN`.
- `terraform fmt -check -recursive` runs in the lint job.
- Checkov runs in job 4 and uploads SARIF to code scanning.

**Sources**

- [AWS Prescriptive Guidance: Terraform structure](https://docs.aws.amazon.com/prescriptive-guidance/latest/terraform-aws-provider-best-practices/structure.html)
- [AWS Security blog: GitHub Actions OIDC](https://aws.amazon.com/blogs/security/use-iam-roles-to-connect-github-actions-to-actions-in-aws/)
- [aws-actions/configure-aws-credentials README](https://github.com/aws-actions/configure-aws-credentials)

---

## 6. DevSecOps pipeline ordering

**Key takeaways**

- Run **cheap + fast** scans first (lint, hadolint) so expensive jobs
  never start on obviously broken PRs.
- Run **source-code scans** (SCA, IaC) in parallel after lint.
- **Build → image scan** is sequential — you can only scan what you've
  built.
- Block merges on **Critical + High** with `--ignore-unfixed` for Trivy.
  Unfixed CVEs with no upstream patch are noise.
- Manifest bumps run only on `push`, AI scans only on `pull_request`
  — avoids double-work and keeps signals separated by trigger.

**Applied in template** — exactly the 8-job DAG in
[cicd/.github/workflows/ci-devsecops.yml](../cicd/.github/workflows/ci-devsecops.yml):

```
(1 lint ‖ 2 hadolint) → (3 npm-audit+osv ‖ 4 checkov) → 5 build-push → 6 trivy
                                                                        ├─ 7 k8s-bump (push only)
                                                                        └─ 8 sim.ai (PR only)
```

**Sources**

- [Checkov vs Trivy shift-left](https://hostingx.co.il/articles/terraform-devsecops-checkov-trivy)
- [Building a secure GitLab pipeline (transferable patterns)](https://manabpokhrel7.medium.com/building-a-secure-gitlab-ci-cd-pipeline-with-sast-tools-gitleaks-hadolint-checkov-semgrep-8bd5501ec841)

---

## 7. Observability at scale

**Key takeaways**

- **Cardinality kills Prometheus** before storage does. Never put
  user IDs, request IDs, or high-entropy labels on metrics.
- Loki retention is controlled by the **compactor**, not the TSDB.
  Enable `retention_enabled` or logs live forever.
- For truly managed, **AMP (Prometheus) + AMG (Grafana)** are worth
  the price if you don't want to operate the stack.
- Ship logs from Fargate via **FireLens + Fluent Bit Loki output**;
  avoid CloudWatch if Loki is your system of record (double billing).
- If using FireLens with `storage.total_limit_size`, raise Fargate
  **ephemeral storage** past 20 GiB or you'll drop logs under load.

**Applied in template**

- Prometheus scrape interval 15s; app exposes `/metrics` via
  `prom-client` with histograms (not just counters).
- Loki compactor + 14-day retention in `loki/config.yaml`.
- Grafana provisioning with three data sources (Prom/Loki/CloudWatch)
  and an API RED dashboard pre-baked.
- Monitoring README explains FireLens sidecar pattern + AMP/AMG
  tradeoff.

**Sources**

- [Grafana Labs: high-cardinality monitoring](https://grafana.com/blog/2022/12/02/monitoring-high-cardinality-jobs-with-grafana-grafana-loki-and-prometheus/)
- [Loki retention docs](https://grafana.com/docs/loki/latest/operations/storage/retention/)
- [AMP FAQ](https://aws.amazon.com/prometheus/faqs/)
- [FireLens for Fargate](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/using_firelens.html)

---

## 8. RDS Postgres

**Key takeaways**

- `rds.force_ssl = 1` — refuse unencrypted connections.
- Multi-AZ **DB instance** covers HA; Multi-AZ **DB cluster** adds
  readable standbys at higher cost. Default to instance; upgrade
  when you need read scaling.
- IAM database authentication works but **caps at ~200 new
  connections/sec** and tokens expire every 15 min — pair with a
  pooler or skip for high-conn workloads.
- **Performance Insights + Enhanced Monitoring** are cheap and worth
  enabling everywhere.

**Applied in template**

- `rds.force_ssl=1` in the parameter group.
- Performance Insights + Enhanced Monitoring on by default.
- Master password generated and stored in Secrets Manager; never
  appears in tfvars or state output (marked sensitive).
- `multi_az = true` for prod only; dev runs single-AZ to save cost.

**Sources**

- [AWS RDS best practices](https://docs.aws.amazon.com/AmazonRDS/latest/UserGuide/CHAP_BestPractices.html)
- [AWS blog: RDS IAM authentication](https://aws.amazon.com/blogs/database/securing-amazon-rds-and-aurora-postgresql-database-access-with-iam-authentication/)
- [re:Post: Multi-AZ Cluster vs Instance](https://repost.aws/questions/QUyN1UMa3XS9KXlLwAMNtCWw/which-is-better-multi-az-db-cluster-or-multi-az-db-instance-for-amazon-rds-for-postgresql)
