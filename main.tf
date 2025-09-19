provider "aws" {
  region = var.aws_region

  default_tags {
    tags = var.default_tags
  }
}

terraform {
  required_version = ">= 1.0.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0.0"
    }
    archive = {
      source  = "hashicorp/archive"
      version = ">= 2.3.0"
    }
  }

  backend "s3" {
    bucket         = "bedrock-private-gpt-tfstate-gsaravanan"
    key            = "bedrock-private-gpt/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "terraform-state-lock"
    encrypt        = true
  }
}

provider "archive" {}

locals {
  project_name = "${var.project_prefix}-${var.environment}"
  common_tags = merge(var.default_tags, {
    Environment = var.environment
    Project     = var.project_prefix
    ManagedBy   = "Terraform"
  })
}

module "networking" {
  source = "./modules/networking"

  project_name       = local.project_name
  environment        = var.environment
  vpc_cidr           = var.vpc_cidr
  availability_zones = var.availability_zones
  private_subnets    = var.private_subnets
  public_subnets     = var.public_subnets
  enable_nat_gateway = var.enable_nat_gateway
  single_nat_gateway = var.single_nat_gateway
  tags               = local.common_tags
}

module "security" {
  source = "./modules/security"

  project_name                 = local.project_name
  environment                  = var.environment
  cognito_user_pool_name       = "${local.project_name}-user-pool"
  cognito_client_name          = "${local.project_name}-client"
  kms_key_deletion_window_days = var.kms_key_deletion_window_days
  tags                         = local.common_tags
  vpc_id                       = module.networking.vpc_id
}

module "storage" {
  source = "./modules/storage"

  project_name                = local.project_name
  environment                 = var.environment
  s3_bucket_prefix            = var.s3_bucket_prefix
  dynamodb_table_name         = "${local.project_name}-conversations"
  dynamodb_billing_mode       = var.dynamodb_billing_mode
  dynamodb_read_capacity      = var.dynamodb_read_capacity
  dynamodb_write_capacity     = var.dynamodb_write_capacity
  s3_force_destroy            = var.s3_force_destroy
  kms_key_arn                 = module.security.kms_key_arn
  tags                        = local.common_tags
  enable_dynamodb_autoscaling = var.enable_dynamodb_autoscaling
  dynamodb_min_capacity       = var.dynamodb_min_capacity
  dynamodb_max_capacity       = var.dynamodb_max_capacity
  dynamodb_target_value       = var.dynamodb_target_value
}

module "lambda" {
  source = "./modules/lambda"

  project_name                 = local.project_name
  environment                  = var.environment
  vpc_id                       = module.networking.vpc_id
  private_subnet_ids           = module.networking.private_subnet_ids
  lambda_function_name         = "${local.project_name}-inference"
  lambda_runtime               = var.lambda_runtime
  lambda_handler               = var.lambda_handler
  lambda_memory_size           = var.lambda_memory_size
  lambda_timeout               = var.lambda_timeout
  lambda_reserved_concurrency  = var.lambda_reserved_concurrency
  lambda_environment_variables = merge(var.lambda_environment_variables, {
    BEDROCK_MODEL_ID = var.bedrock_model_id
    S3_BUCKET_NAME   = module.storage.s3_bucket_name
    DYNAMODB_TABLE   = module.storage.dynamodb_table_name
    KMS_KEY_ARN      = module.security.kms_key_arn
  })
  tags                        = local.common_tags
  lambda_code_path            = "${path.module}/lambda_code"
  bedrock_policy_arn          = module.security.bedrock_policy_arn
  dynamodb_table_arn          = module.storage.dynamodb_table_arn
  s3_bucket_arn               = module.storage.s3_bucket_arn
  kms_key_arn                 = module.security.kms_key_arn
  cloudwatch_logs_policy_arn  = module.monitoring.cloudwatch_logs_policy_arn
}

module "api_gateway" {
  source = "./modules/api_gateway"

  project_name             = local.project_name
  environment              = var.environment
  api_name                 = "${local.project_name}-api"
  lambda_function_name     = module.lambda.lambda_function_name
  lambda_function_arn      = module.lambda.lambda_function_arn
  lambda_function_invoke_arn = module.lambda.lambda_function_invoke_arn
  cognito_user_pool_arn    = module.security.cognito_user_pool_arn
  cognito_user_pool_client_id = module.security.cognito_user_pool_client_id
  tags                     = local.common_tags
  api_gateway_throttling_rate_limit = var.api_gateway_throttling_rate_limit
  api_gateway_throttling_burst_limit = var.api_gateway_throttling_burst_limit
}

module "monitoring" {
  source = "./modules/monitoring"

  project_name                = local.project_name
  environment                 = var.environment
  lambda_function_name        = module.lambda.lambda_function_name
  api_gateway_name            = module.api_gateway.api_gateway_name
  dynamodb_table_name         = module.storage.dynamodb_table_name
  s3_bucket_name              = module.storage.s3_bucket_name
  alarm_email                 = var.alarm_email
  tags                        = local.common_tags
  enable_grafana              = var.enable_grafana
  grafana_workspace_name      = "${local.project_name}-grafana"
  cloudwatch_logs_retention_days = var.cloudwatch_logs_retention_days
}