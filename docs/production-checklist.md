# Production readiness checklist

Tick before cutting over real traffic.

## Scalability

- [ ] `desired_count >= 3` across >= 2 AZs
- [ ] Target-tracking autoscaling set on CPU (60%) and memory (70%)
- [ ] ALB idle timeout tuned to your slowest legitimate request
- [ ] RDS instance class sized from a real load test, not a guess
- [ ] Connection pooling on the app side (e.g. pgBouncer / built-in)
- [ ] Load test run against staging that mirrors prod sizing

## Reliability

- [ ] Multi-AZ RDS with automated backups and point-in-time recovery
- [ ] NAT gateway per AZ (no SPOF) in prod
- [ ] CodeDeploy canary config slower than dev (`Canary10Percent5Min`)
- [ ] CloudWatch alarms wired to the deployment group (halts + rolls back)
- [ ] Runbook for common incidents in `docs/runbooks/`
- [ ] Backup restoration tested end-to-end in the last 90 days

## Observability

- [ ] `/healthz` (liveness) and `/readyz` (readiness) separated
- [ ] `/metrics` exposed and scraped; RED dashboard in Grafana
- [ ] Logs structured JSON, shipped to Loki/OpenSearch
- [ ] Correlation IDs / trace IDs emitted on every request
- [ ] On-call paging route tested (not just configured)
- [ ] SLOs defined; error-budget policy agreed with the business

## Security

- [ ] OIDC-only for CI/CD; no static AWS keys in GitHub
- [ ] Prod GitHub Environment requires reviewers
- [ ] Task role has **zero** `*` resources
- [ ] Secrets from Secrets Manager, never env vars
- [ ] TLS 1.3 on ALB; HTTP redirected
- [ ] WAF in front of the ALB if you accept public traffic
- [ ] GuardDuty + Security Hub enabled at the account level
- [ ] Image scan blocks CRITICAL/HIGH; PRs blocked on fail

## Cost

- [ ] VPC endpoints for S3 (+ optional ECR, Logs, STS) to cut NAT $
- [ ] ECR lifecycle policies prune old images
- [ ] CloudWatch log retention set per env (7 / 30 / 90 days)
- [ ] Dev uses single NAT gateway + Fargate Spot
- [ ] Prod on-demand only; dev/staging allowed Spot
- [ ] Compute savings plan once usage stabilizes (≥ 3 months)
- [ ] Cost Explorer anomaly detection enabled

## Operational

- [ ] Deployment pipeline runs end-to-end in < 20 min
- [ ] Rollback tested (kill a task set, verify auto-recovery)
- [ ] Terraform `plan` posted on PRs
- [ ] Drift detection job (nightly `terraform plan` + alert)
- [ ] Tag policy enforced (`Project`, `Environment`, `Owner`)
