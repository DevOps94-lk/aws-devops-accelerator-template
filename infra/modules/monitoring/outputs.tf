output "alarm_names" {
  value = [
    aws_cloudwatch_metric_alarm.tg_5xx.alarm_name,
    aws_cloudwatch_metric_alarm.tg_latency.alarm_name,
    aws_cloudwatch_metric_alarm.svc_cpu.alarm_name,
  ]
}

output "sns_topic_arn" { value = aws_sns_topic.ops.arn }
