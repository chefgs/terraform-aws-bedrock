output "vpc_id" {
  description = "The ID of the VPC"
  value       = module.networking.vpc_id
}

output "private_subnet_ids" {
  description = "The IDs of the private subnets"
  value       = module.networking.private_subnet_ids
}

output "public_subnet_ids" {
  description = "The IDs of the public subnets"
  value       = module.networking.public_subnet_ids
}

output "kms_key_arn" {
  description = "The ARN of the KMS key used for encryption"
  value       = module.security.kms_key_arn
}

output "cognito_user_pool_id" {
  description = "The ID of the Cognito User Pool"
  value       = module.security.cognito_user_pool_id
}

output "cognito_user_pool_client_id" {
  description = "The ID of the Cognito User Pool Client"
  value       = module.security.cognito_user_pool_client_id
}

output "s3_bucket_name" {
  description = "The name of the S3 bucket for conversation history"
  value       = module.storage.s3_bucket_name
}

output "dynamodb_table_name" {
  description = "The name of the DynamoDB table for conversation state"
  value       = module.storage.dynamodb_table_name
}

output "lambda_function_name" {
  description = "The name of the Lambda function"
  value       = module.lambda.lambda_function_name
}

output "lambda_function_arn" {
  description = "The ARN of the Lambda function"
  value       = module.lambda.lambda_function_arn
}

output "api_gateway_invoke_url" {
  description = "The URL to invoke the API Gateway"
  value       = module.api_gateway.api_gateway_invoke_url
}

output "api_gateway_stage_name" {
  description = "The name of the API Gateway stage"
  value       = module.api_gateway.api_gateway_stage_name
}

output "cloudwatch_log_group_name" {
  description = "The name of the CloudWatch Log Group for the Lambda function"
  value       = module.monitoring.cloudwatch_log_group_name
}

output "grafana_workspace_endpoint" {
  description = "The endpoint of the Grafana workspace, if enabled"
  value       = var.enable_grafana ? module.monitoring.grafana_workspace_endpoint : null
}