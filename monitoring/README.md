# Monitoring stack

Local / self-hosted observability based on Prometheus + Grafana + Loki.

## Quick start (local)

```bash
cd monitoring
GRAFANA_ADMIN_PASSWORD=admin docker compose up -d
open http://localhost:3000    # admin / admin
```

## What ships

- **Prometheus** scrapes `/metrics` from the API (via file SD) and from
  `yace` for AWS CloudWatch metrics.
- **Loki** stores application logs. Ship from ECS via the FireLens +
  Fluent Bit sidecar using the Loki plugin (preferred) or via a
  CloudWatch → Loki connector.
- **Grafana** comes pre-wired with Prometheus, Loki, and CloudWatch data
  sources and ships with an **API Overview** dashboard (RED metrics +
  log panel).
- **Alertmanager** fans out to Slack + PagerDuty.

## Production variants

| Need                              | Recommendation                                     |
|-----------------------------------|----------------------------------------------------|
| Don't want to run Prometheus      | **Amazon Managed Prometheus (AMP)**                |
| Don't want to run Grafana         | **Amazon Managed Grafana (AMG)**                   |
| Don't want to run Loki            | **OpenSearch Service** w/ Fluent Bit → Data Prep.  |
| Metric cardinality is blowing up  | Aggregate at the scraper, drop high-card labels    |

## Logging from ECS Fargate

Task definition sidecar (FireLens + Fluent Bit):

```json
{
  "name": "log_router",
  "image": "public.ecr.aws/aws-observability/aws-for-fluent-bit:stable",
  "essential": true,
  "firelensConfiguration": { "type": "fluentbit" }
}
```

And on the app container:

```json
"logConfiguration": {
  "logDriver": "awsfirelens",
  "options": {
    "Name": "loki",
    "Url": "https://loki.monitoring.internal/loki/api/v1/push",
    "Labels": "{job=\"api\",env=\"$(ENVIRONMENT)\"}"
  }
}
```
