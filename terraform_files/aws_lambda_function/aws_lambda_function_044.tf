provider "aws" {
  region = "your_aws_region"
}

resource "aws_dynamodb_table" "bucket_details" {
  name           = "bucket_details"
  billing_mode   = "PAY_PER_REQUEST"
  hash_key       = "bucket_name"
  attribute {
    name = "bucket_name"
    type = "S"
  }
  attribute {
    name = "creation_date"
    type = "S"
  }
}

resource "aws_lambda_function" "s3_bucket_trigger" {
  filename      = "lambda_function_payload.zip"
  function_name = "s3_bucket_trigger_lambda"
  role          = aws_iam_role.lambda_exec_role.arn
  handler       = "lambda_function.lambda_handler"
  runtime       = "python3.8"

  environment {
    variables = {
      DYNAMODB_TABLE_NAME = aws_dynamodb_table.bucket_details.name
    }
  }

  # Trigger configuration
  # This triggers the lambda whenever a new S3 bucket is created
  event_source {
    source_arn = aws_s3_bucket.bucket.arn
    events     = ["s3:ObjectCreated:*"]
  }
}

resource "aws_s3_bucket" "bucket" {
  bucket = "your_bucket_name"
  acl    = "private"
  # Add any other bucket configuration you need here
}

resource "aws_iam_role" "lambda_exec_role" {
  name = "lambda_exec_role"

  assume_role_policy = <<EOF
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {
        "Service": "lambda.amazonaws.com"
      },
      "Action": "sts:AssumeRole"
    }
  ]
}
EOF
}

resource "aws_iam_role_policy_attachment" "lambda_exec_role_attachment" {
  role       = aws_iam_role.lambda_exec_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}
