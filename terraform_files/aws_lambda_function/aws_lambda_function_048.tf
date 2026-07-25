Certainly! I've added an output block to display the API Gateway URL in the same Terraform code. Here's the modified code:

```terraform
provider "aws" {
  region     = "us-east-1"
  access_key = "your_"
  secret_key = ""
}

# IAM Role for Lambda function
resource "aws_iam_role" "lambda_execution_role" {
  name = "LambdaExecutionRoleForConnectWithResources"

  assume_role_policy = jsonencode({
    Version   = "2012-10-17",
    Statement = [{
      Effect    = "Allow",
      Principal = {
        Service = "lambda.amazonaws.com"
      },
      Action    = "sts:AssumeRole"
    }]
  })
}

# Inline IAM Policy generating necessary permissions
resource "aws_iam_policy" "lambda_policy" {
  name        = "lambda_policy"
  description = "Inline policy for lambda execution role"

  policy = jsonencode({
    Version   = "2012-10-17",
    Statement = [{
      Effect   = "Allow",
      Action   = [
        "logs:CreateLogGroup",
        "logs:CreateLogStream",
        "logs:PutLogEvents",
        "s3:ListAllMyBuckets",
        "dynamodb:PutItem",
        "dynamodb:Scan",
        "dynamodb:GetItem",
        "dynamodb:Query",
        "execute-api:Invoke"
      ],
      Resource = "*"
    }]
  })
}

# Attach policy to role
resource "aws_iam_role_policy_attachment" "lambda_attachment_policy" {
  policy_arn = aws_iam_policy.lambda_policy.arn
  role       = aws_iam_role.lambda_execution_role.name
}

# Convert ZIP file
data "archive_file" "lambda_function" {
  type        = "zip"
  source_file = "lambda_function.py"
  output_path = "outputs/lambda_function.zip"
}

# Lambda Function
resource "aws_lambda_function" "my_lambda_function" {
  function_name = "my_lambda_function"
  handler       = "lambda_function.lambda_handler"
  runtime       = "python3.11"
  filename      = "outputs/lambda_function.zip"
  role          = aws_iam_role.lambda_execution_role.arn
}

# Create API Gateway
resource "aws_api_gateway_rest_api" "my_api" {
  name        = "my_api"
  description = "This is my API for testing purposes"

  # Enable CloudWatch logging
  logging_configuration {
    log_destination_arn = "arn:aws:logs:us-east-1:123456789012:log-group:/aws/api-gateway/my-api:*"
    execution_logging_on = true
    log_level = "INFO"
  }
}

# Create API Resource
resource "aws_api_gateway_resource" "my_resource" {
  rest_api_id = aws_api_gateway_rest_api.my_api.id
  parent_id   = aws_api_gateway_rest_api.my_api.root_resource_id
  path_part   = "my_resource"

  # Enable cross-region configuration
  resource_cross_region_replica {
    region_name = "us-west-2"
  }
}

# Create API Method
resource "aws_api_gateway_method" "my_method" {
  rest_api_id   = aws_api_gateway_rest_api.my_api.id
  resource_id   = aws_api_gateway_resource.my_resource.id
  http_method   = "POST"
  authorization = "AWS_IAM"

  request_parameters = {
    "method.request.header.x-api-key" = true
  }
}

# API Gateway Integration
resource "aws_api_gateway_integration" "my_integration" {
  rest_api_id          = aws_api_gateway_rest_api.my_api.id
  resource_id          = aws_api_gateway_resource.my_resource.id
  http_method          = aws_api_gateway_method.my_method.http_method
  integration_http_method = "POST"
  type                 = "AWS_PROXY"
  uri                  = aws_lambda_function.my_lambda_function.invoke_arn
}

# API Gateway Deployment
resource "aws_api_gateway_deployment" "my_deployment" {
  depends_on    = [aws_lambda_function.my_lambda_function]
  rest_api_id   = aws_api_gateway_rest_api.my_api.id
  stage_name    = "prod"
}

# IAM policy for DynamoDB access
resource "aws_iam_user_policy" "dynamodb_policy" {
  name   = "dynamodb_policy"
  user   = "api_gateway"

  policy = jsonencode({
    Version   = "2012-10-17",
    Statement = [{
      Effect    = "Allow",
      Action    = "dynamodb:DescribeContinuousBackups",
      Resource  = aws_dynamodb_table.my_table.arn
    }]
  })
}

# DynamoDB table
resource "aws_dynamodb_table" "my_table" {
  name         = "my_table"
  hash_key     = "BucketName"

  attribute {
    name = "BucketName"
    type = "S"
  }

  billing_mode = "PAY_PER_REQUEST"
}

# API Key
resource "aws_api_gateway_api_key" "my_api_key" {
  name        = "my_api_key"
  description = "API key for my API"
  enabled     = true
}

# Usage Plan
resource "aws_api_gateway_usage_plan" "my_usage_plan" {
  name        = "my_usage_plan"
  description = "Usage plan for my API"

  api_stages {
    api_id = aws_api_gateway_rest_api.my_api.id
    stage  = aws_api_gateway_deployment.my_deployment.stage_name
  }
}

# Usage Plan Key
resource "aws_api_gateway_usage_plan_key" "my_usage_plan_key" {
  key_id        = aws_api_gateway_api_key.my_api_key.id
  usage_plan_id = aws_api_gateway_usage_plan.my_usage_plan.id
  key_type      = "API_KEY"
}

# EventBridge Rule for testing Lambda automatically
resource "aws_cloudwatch_event_rule" "test_lambda_rule" {
  name        = "test_lambda_rule"
  description = "Trigger Lambda for automatic testing"
  schedule_expression = "cron(0 0 * * ? *)" # Runs daily at midnight UTC

  # Specify the Lambda function as the target
  target {
    arn = aws_lambda_function.my_lambda_function.arn
    id  = "test_lambda_target"
  }
}

# EventBridge Rule for deploying API Gateway automatically
resource "aws_cloudwatch_event_rule" "deploy_api_gateway_rule" {
  name        = "deploy_api_gateway_rule"
  description = "Trigger API Gateway deployment automatically"
  event_pattern = jsonencode({
    source = ["aws.apigateway"],
    detail_type = ["AWS API Call via CloudTrail"],
    detail = {
      eventSource = ["apigateway.amazonaws.com"],
      eventName = ["CreateDeployment", "UpdateDeployment"]
    }
  })

  # Specify the API Gateway deployment as the target
  target {
    arn = aws_api_gateway_deployment.my_deployment.arn
    id  = "deploy_api_gateway_target"
  }
}

# Output the API Gateway URL
output "api_url" {
  value       = aws_api_gateway_deployment.my_deployment.invoke
