# Create S3 bucket for conversation history
resource "aws_s3_bucket" "main" {
  bucket = "${var.s3_bucket_prefix}-${var.environment}-${random_string.suffix.result}"
  force_destroy = var.s3_force_destroy

  tags = merge(var.tags, {
    Name = "${var.project_name}-s3-bucket"
  })
}

# Create random suffix for S3 bucket name
resource "random_string" "suffix" {
  length  = 8
  special = false
  upper   = false
}

# Configure S3 bucket versioning
resource "aws_s3_bucket_versioning" "main" {
  bucket = aws_s3_bucket.main.id
  versioning_configuration {
    status = "Enabled"
  }
}

# Configure S3 bucket server-side encryption
resource "aws_s3_bucket_server_side_encryption_configuration" "main" {
  bucket = aws_s3_bucket.main.id

  rule {
    apply_server_side_encryption_by_default {
      kms_master_key_id = var.kms_key_arn
      sse_algorithm     = "aws:kms"
    }
  }
}

# Configure S3 bucket lifecycle rules
resource "aws_s3_bucket_lifecycle_configuration" "main" {
  bucket = aws_s3_bucket.main.id

  rule {
    id     = "transition-to-standard-ia"
    status = "Enabled"
    
    filter {
      prefix = ""
    }

    transition {
      days          = 30
      storage_class = "STANDARD_IA"
    }

    transition {
      days          = 90
      storage_class = "GLACIER"
    }

    expiration {
      days = 365
    }
  }
}

# Block public access to S3 bucket
resource "aws_s3_bucket_public_access_block" "main" {
  bucket = aws_s3_bucket.main.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Create DynamoDB table for conversation state
resource "aws_dynamodb_table" "main" {
  name           = var.dynamodb_table_name
  billing_mode   = var.dynamodb_billing_mode
  read_capacity  = var.dynamodb_billing_mode == "PROVISIONED" ? var.dynamodb_read_capacity : null
  write_capacity = var.dynamodb_billing_mode == "PROVISIONED" ? var.dynamodb_write_capacity : null
  hash_key       = "conversation_id"
  range_key      = "message_id"

  attribute {
    name = "conversation_id"
    type = "S"
  }

  attribute {
    name = "message_id"
    type = "S"
  }

  attribute {
    name = "user_id"
    type = "S"
  }

  attribute {
    name = "timestamp"
    type = "N"
  }

  global_secondary_index {
    name               = "UserIdIndex"
    hash_key           = "user_id"
    range_key          = "timestamp"
    write_capacity     = var.dynamodb_billing_mode == "PROVISIONED" ? var.dynamodb_write_capacity : null
    read_capacity      = var.dynamodb_billing_mode == "PROVISIONED" ? var.dynamodb_read_capacity : null
    projection_type    = "ALL"
  }

  point_in_time_recovery {
    enabled = true
  }

  server_side_encryption {
    enabled     = true
    kms_key_arn = var.kms_key_arn
  }

  ttl {
    attribute_name = "ttl"
    enabled        = true
  }

  tags = merge(var.tags, {
    Name = var.dynamodb_table_name
  })
}

# Create DynamoDB autoscaling for read capacity
resource "aws_appautoscaling_target" "dynamodb_table_read_target" {
  count              = var.enable_dynamodb_autoscaling && var.dynamodb_billing_mode == "PROVISIONED" ? 1 : 0
  max_capacity       = var.dynamodb_max_capacity
  min_capacity       = var.dynamodb_min_capacity
  resource_id        = "table/${aws_dynamodb_table.main.name}"
  scalable_dimension = "dynamodb:table:ReadCapacityUnits"
  service_namespace  = "dynamodb"
}

resource "aws_appautoscaling_policy" "dynamodb_table_read_policy" {
  count              = var.enable_dynamodb_autoscaling && var.dynamodb_billing_mode == "PROVISIONED" ? 1 : 0
  name               = "DynamoDBReadCapacityUtilization:${aws_appautoscaling_target.dynamodb_table_read_target[0].resource_id}"
  policy_type        = "TargetTrackingScaling"
  resource_id        = aws_appautoscaling_target.dynamodb_table_read_target[0].resource_id
  scalable_dimension = aws_appautoscaling_target.dynamodb_table_read_target[0].scalable_dimension
  service_namespace  = aws_appautoscaling_target.dynamodb_table_read_target[0].service_namespace

  target_tracking_scaling_policy_configuration {
    predefined_metric_specification {
      predefined_metric_type = "DynamoDBReadCapacityUtilization"
    }
    target_value = var.dynamodb_target_value
  }
}

# Create DynamoDB autoscaling for write capacity
resource "aws_appautoscaling_target" "dynamodb_table_write_target" {
  count              = var.enable_dynamodb_autoscaling && var.dynamodb_billing_mode == "PROVISIONED" ? 1 : 0
  max_capacity       = var.dynamodb_max_capacity
  min_capacity       = var.dynamodb_min_capacity
  resource_id        = "table/${aws_dynamodb_table.main.name}"
  scalable_dimension = "dynamodb:table:WriteCapacityUnits"
  service_namespace  = "dynamodb"
}

resource "aws_appautoscaling_policy" "dynamodb_table_write_policy" {
  count              = var.enable_dynamodb_autoscaling && var.dynamodb_billing_mode == "PROVISIONED" ? 1 : 0
  name               = "DynamoDBWriteCapacityUtilization:${aws_appautoscaling_target.dynamodb_table_write_target[0].resource_id}"
  policy_type        = "TargetTrackingScaling"
  resource_id        = aws_appautoscaling_target.dynamodb_table_write_target[0].resource_id
  scalable_dimension = aws_appautoscaling_target.dynamodb_table_write_target[0].scalable_dimension
  service_namespace  = aws_appautoscaling_target.dynamodb_table_write_target[0].service_namespace

  target_tracking_scaling_policy_configuration {
    predefined_metric_specification {
      predefined_metric_type = "DynamoDBWriteCapacityUtilization"
    }
    target_value = var.dynamodb_target_value
  }
}

# Create DynamoDB autoscaling for GSI read capacity
resource "aws_appautoscaling_target" "dynamodb_index_read_target" {
  count              = var.enable_dynamodb_autoscaling && var.dynamodb_billing_mode == "PROVISIONED" ? 1 : 0
  max_capacity       = var.dynamodb_max_capacity
  min_capacity       = var.dynamodb_min_capacity
  resource_id        = "table/${aws_dynamodb_table.main.name}/index/UserIdIndex"
  scalable_dimension = "dynamodb:index:ReadCapacityUnits"
  service_namespace  = "dynamodb"
}

resource "aws_appautoscaling_policy" "dynamodb_index_read_policy" {
  count              = var.enable_dynamodb_autoscaling && var.dynamodb_billing_mode == "PROVISIONED" ? 1 : 0
  name               = "DynamoDBReadCapacityUtilization:${aws_appautoscaling_target.dynamodb_index_read_target[0].resource_id}"
  policy_type        = "TargetTrackingScaling"
  resource_id        = aws_appautoscaling_target.dynamodb_index_read_target[0].resource_id
  scalable_dimension = aws_appautoscaling_target.dynamodb_index_read_target[0].scalable_dimension
  service_namespace  = aws_appautoscaling_target.dynamodb_index_read_target[0].service_namespace

  target_tracking_scaling_policy_configuration {
    predefined_metric_specification {
      predefined_metric_type = "DynamoDBReadCapacityUtilization"
    }
    target_value = var.dynamodb_target_value
  }
}

# Create DynamoDB autoscaling for GSI write capacity
resource "aws_appautoscaling_target" "dynamodb_index_write_target" {
  count              = var.enable_dynamodb_autoscaling && var.dynamodb_billing_mode == "PROVISIONED" ? 1 : 0
  max_capacity       = var.dynamodb_max_capacity
  min_capacity       = var.dynamodb_min_capacity
  resource_id        = "table/${aws_dynamodb_table.main.name}/index/UserIdIndex"
  scalable_dimension = "dynamodb:index:WriteCapacityUnits"
  service_namespace  = "dynamodb"
}

resource "aws_appautoscaling_policy" "dynamodb_index_write_policy" {
  count              = var.enable_dynamodb_autoscaling && var.dynamodb_billing_mode == "PROVISIONED" ? 1 : 0
  name               = "DynamoDBWriteCapacityUtilization:${aws_appautoscaling_target.dynamodb_index_write_target[0].resource_id}"
  policy_type        = "TargetTrackingScaling"
  resource_id        = aws_appautoscaling_target.dynamodb_index_write_target[0].resource_id
  scalable_dimension = aws_appautoscaling_target.dynamodb_index_write_target[0].scalable_dimension
  service_namespace  = aws_appautoscaling_target.dynamodb_index_write_target[0].service_namespace

  target_tracking_scaling_policy_configuration {
    predefined_metric_specification {
      predefined_metric_type = "DynamoDBWriteCapacityUtilization"
    }
    target_value = var.dynamodb_target_value
  }
}