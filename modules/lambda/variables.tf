variable "project_name" {
  description = "The name of the project"
  type        = string
}

variable "environment" {
  description = "The environment (dev, staging, prod)"
  type        = string
}

variable "vpc_id" {
  description = "The ID of the VPC"
  type        = string
}

variable "private_subnet_ids" {
  description = "The IDs of the private subnets"
  type        = list(string)
}

variable "lambda_function_name" {
  description = "The name of the Lambda function"
  type        = string
}

variable "lambda_runtime" {
  description = "The runtime for the Lambda function"
  type        = string
  default     = "python3.10"
}

variable "lambda_handler" {
  description = "The handler for the Lambda function"
  type        = string
  default     = "lambda_handler.handler"
}

variable "lambda_memory_size" {
  description = "The memory size for the Lambda function (MB)"
  type        = number
  default     = 1024
}

variable "lambda_timeout" {
  description = "The timeout for the Lambda function (seconds)"
  type        = number
  default     = 300
}

variable "lambda_reserved_concurrency" {
  description = "The reserved concurrency for the Lambda function (-1 for no reservation)"
  type        = number
  default     = -1
}

variable "lambda_environment_variables" {
  description = "Environment variables for the Lambda function"
  type        = map(string)
  default     = {}
}

variable "tags" {
  description = "Tags to apply to resources"
  type        = map(string)
  default     = {}
}

variable "lambda_code_path" {
  description = "Path to the Lambda code directory"
  type        = string
}

variable "bedrock_policy_arn" {
  description = "The ARN of the Bedrock policy"
  type        = string
}

variable "dynamodb_table_arn" {
  description = "The ARN of the DynamoDB table"
  type        = string
}

variable "s3_bucket_arn" {
  description = "The ARN of the S3 bucket"
  type        = string
}

variable "kms_key_arn" {
  description = "The ARN of the KMS key"
  type        = string
}

variable "cloudwatch_logs_policy_arn" {
  description = "The ARN of the CloudWatch Logs policy"
  type        = string
}