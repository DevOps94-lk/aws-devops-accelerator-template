project     = "accelerator"
environment = "staging"
region      = "eu-west-1"
azs         = ["eu-west-1a", "eu-west-1b", "eu-west-1c"]

vpc_cidr            = "10.20.0.0/16"
single_nat_gateway  = false     # per-AZ NATs for realistic HA

service_name        = "api"
container_port      = 3000

cpu                 = 512
memory              = 1024
desired_count       = 2
autoscaling_min     = 2
autoscaling_max     = 6
fargate_spot_weight = 1         # some spot is fine in staging

db_instance_class   = "db.t4g.medium"

acm_certificate_arn = "arn:aws:acm:eu-west-1:123456789012:certificate/REPLACE-ME"
alert_emails        = ["ops@example.com"]
