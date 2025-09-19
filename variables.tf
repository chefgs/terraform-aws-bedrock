variable "aws_region" {
  description = "The AWS region to deploy resources"
  type        = string
  default     = "us-east-1"
}

variable "project_prefix" {
  description = "Prefix to be used for resource naming"
  type        = string
  default     = "private-gpt"
}

variable "environment" {
  description = "Environment name (e.g., dev, prod, staging)"
  type        = string
  default     = "dev"
}

variable "default_tags" {
  description = "Default tags to apply to all resources"
  type        = map(string)
  default     = {
    ManagedBy = "Terraform"
    Project   = "PrivateGPT"
  }
}

# Networking variables
variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "availability_zones" {
  description = "List of availability zones to use"
  type        = list(string)
  default     = ["us-east-1a", "us-east-1b"]
}

variable "private_subnets" {
  description = "List of private subnet CIDR blocks"
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24"]
}

variable "public_subnets" {
  description = "List of public subnet CIDR blocks"
  type        = list(string)
  default     = ["10.0.101.0/24", "10.0.102.0/24"]
}

variable "enable_nat_gateway" {
  description = "Enable NAT Gateway for private subnets"
  type        = bool
  default     = true
}

variable "single_nat_gateway" {
  description = "Use a single NAT Gateway for all private subnets"
  type        = bool
  default     = true
}

# Security variables
variable "kms_key_deletion_window_days" {
  description = "KMS key deletion window in days"
  type        = number
  default     = 30
}

# Storage variables
variable "s3_bucket_prefix" {
  description = "Prefix for the S3 bucket name"
  type        = string
  default     = "private-gpt-conversations"
}

variable "s3_force_destroy" {
  description = "Allow S3 bucket to be destroyed even if it contains objects"
  type        = bool
  default     = false
}

variable "dynamodb_billing_mode" {
  description = "DynamoDB billing mode (PROVISIONED or PAY_PER_REQUEST)"
  type        = string
  default     = "PROVISIONED"
}

variable "dynamodb_read_capacity" {
  description = "DynamoDB read capacity units (only used if billing_mode is PROVISIONED)"
  type        = number
  default     = 5
}

variable "dynamodb_write_capacity" {
  description = "DynamoDB write capacity units (only used if billing_mode is PROVISIONED)"
  type        = number
  default     = 5
}

variable "enable_dynamodb_autoscaling" {
  description = "Enable DynamoDB autoscaling"
  type        = bool
  default     = true
}

variable "dynamodb_min_capacity" {
  description = "DynamoDB minimum capacity units for autoscaling"
  type        = number
  default     = 5
}

variable "dynamodb_max_capacity" {
  description = "DynamoDB maximum capacity units for autoscaling"
  type        = number
  default     = 100
}

variable "dynamodb_target_value" {
  description = "DynamoDB target utilization value for autoscaling"
  type        = number
  default     = 70
}

# Lambda variables
variable "lambda_runtime" {
  description = "Runtime for the Lambda function"
  type        = string
  default     = "python3.10"
}

variable "lambda_handler" {
  description = "Handler for the Lambda function"
  type        = string
  default     = "lambda_handler.handler"
}

variable "lambda_memory_size" {
  description = "Memory size for the Lambda function (MB)"
  type        = number
  default     = 1024
}

variable "lambda_timeout" {
  description = "Timeout for the Lambda function (seconds)"
  type        = number
  default     = 300
}

variable "lambda_reserved_concurrency" {
  description = "Reserved concurrency for the Lambda function (-1 for no reservation)"
  type        = number
  default     = -1
}

variable "lambda_environment_variables" {
  description = "Environment variables for the Lambda function"
  type        = map(string)
  default     = {}
}

variable "bedrock_model_id" {
  description = "AWS Bedrock model ID to use"
  type        = string
  default     = "amazon.titan-text-lite-v1"
}

# API Gateway variables
variable "api_gateway_throttling_rate_limit" {
  description = "API Gateway throttling rate limit"
  type        = number
  default     = 10
}

variable "api_gateway_throttling_burst_limit" {
  description = "API Gateway throttling burst limit"
  type        = number
  default     = 5
}

# Monitoring variables
variable "alarm_email" {
  description = "Email to send CloudWatch alarm notifications"
  type        = string
  default     = "admin@example.com"
}

variable "enable_grafana" {
  description = "Enable Amazon Managed Grafana workspace"
  type        = bool
  default     = false
}

variable "cloudwatch_logs_retention_days" {
  description = "Number of days to retain CloudWatch logs"
  type        = number
  default     = 30
}