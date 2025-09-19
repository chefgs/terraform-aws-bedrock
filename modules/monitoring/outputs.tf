output "cloudwatch_log_group_name" {
  description = "The name of the CloudWatch Log Group for the Lambda function"
  value       = aws_cloudwatch_log_group.lambda_logs.name
}

output "cloudwatch_logs_policy_arn" {
  description = "The ARN of the CloudWatch Logs policy"
  value       = aws_iam_policy.cloudwatch_logs_policy.arn
}

output "sns_topic_arn" {
  description = "The ARN of the SNS topic for alarms"
  value       = aws_sns_topic.alarms.arn
}

output "grafana_workspace_endpoint" {
  description = "The endpoint of the Grafana workspace, if enabled"
  value       = var.enable_grafana ? aws_grafana_workspace.main[0].endpoint : null
}