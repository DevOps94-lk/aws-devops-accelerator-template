project     = "accelerator"
environment = "dev"
region      = "eu-west-1"
azs         = ["eu-west-1a", "eu-west-1b"]

vpc_cidr            = "10.10.0.0/16"
single_nat_gateway  = true

service_name        = "api"
container_port      = 3000

cpu                 = 256
memory              = 512
desired_count       = 1
autoscaling_min     = 1
autoscaling_max     = 3
fargate_spot_weight = 4       # dev happy to run mostly spot

db_instance_class   = "db.t4g.small"

acm_certificate_arn = "arn:aws:acm:eu-west-1:123456789012:certificate/REPLACE-ME"
alert_emails        = ["ops@example.com"]
