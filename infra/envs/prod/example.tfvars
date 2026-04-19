project     = "accelerator"
environment = "prod"
region      = "eu-west-1"
azs         = ["eu-west-1a", "eu-west-1b", "eu-west-1c"]

vpc_cidr            = "10.30.0.0/16"
single_nat_gateway  = false

service_name        = "api"
container_port      = 3000

cpu                 = 1024
memory              = 2048
desired_count       = 3
autoscaling_min     = 3
autoscaling_max     = 30
fargate_spot_weight = 0         # prod = on-demand only

db_instance_class   = "db.m7g.large"

# Slower, safer canary for prod.
deployment_config   = "CodeDeployDefault.ECSCanary10Percent5Minutes"

acm_certificate_arn = "arn:aws:acm:eu-west-1:123456789012:certificate/REPLACE-ME"
alert_emails        = ["oncall@example.com", "platform@example.com"]
