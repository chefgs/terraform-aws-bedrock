variable "project_name" {
  description = "The name of the project"
  type        = string
}

variable "environment" {
  description = "The environment (dev, staging, prod)"
  type        = string
}

variable "s3_bucket_prefix" {
  description = "Prefix for the S3 bucket name"
  type        = string
}

variable "dynamodb_table_name" {
  description = "Name of the DynamoDB table"
  type        = string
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

variable "s3_force_destroy" {
  description = "Allow S3 bucket to be destroyed even if it contains objects"
  type        = bool
  default     = false
}

variable "kms_key_arn" {
  description = "The ARN of the KMS key to use for encryption"
  type        = string
}

variable "tags" {
  description = "Tags to apply to resources"
  type        = map(string)
  default     = {}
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