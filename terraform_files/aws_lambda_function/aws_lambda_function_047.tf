#EventBridge + SQS Setup

resource "aws_cloudwatch_event_bus" "security_alerts" {
  name = "security-alerts-bus"
}

resource "aws_cloudwatch_event_rule" "soar_rule" {
  name           = "soar-alert-rule"
  event_bus_name = aws_cloudwatch_event_bus.security_alerts.name
  event_pattern  = <<EOF
{
  "source": ["onprem.alerts"],
  "detail-type": ["Security Alert"]
}
EOF
}

resource "aws_sqs_queue" "soar_queue" {
  name = "soar-alert-queue"
}

# SQS queue
resource "aws_cloudwatch_event_target" "soar_target" {
  rule           = aws_cloudwatch_event_rule.soar_rule.name
  event_bus_name = aws_cloudwatch_event_bus.security_alerts.name
  arn            = aws_sqs_queue.soar_queue.arn
}

resource "aws_sqs_queue_policy" "eventbridge_to_sqs" {
  queue_url = aws_sqs_queue.soar_queue.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid       = "AllowEventBridgeSend"
      Effect    = "Allow"
      Principal = { Service = "events.amazonaws.com" }
      Action    = "sqs:SendMessage"
      Resource  = aws_sqs_queue.soar_queue.arn
      Condition = {
        ArnEquals = { "aws:SourceArn" = aws_cloudwatch_event_rule.soar_rule.arn }
      }
    }]
  })
}


# Lambda Functions

resource "aws_lambda_function" "rule_engine" {
  function_name    = "soar-rule-engine"
  role             = aws_iam_role.lambda_execution_role.arn
  runtime          = "python3.11"
  handler          = "rule_engine.lambda_handler"
  filename         = "rule_engine.zip"
  source_code_hash = filebase64sha256("rule_engine.zip")

  environment {
    variables = {
      SNS_TOPIC_ARN  = aws_sns_topic.security_alerts.arn
      S3_BUCKET_NAME = aws_s3_bucket.security_logs.bucket
    }
  }

  timeout = 15
}

resource "aws_lambda_event_source_mapping" "rule_engine_trigger" {
  event_source_arn = aws_sqs_queue.soar_queue.arn
  function_name    = aws_lambda_function.rule_engine.arn
  batch_size       = 1
  enabled          = true
}

resource "aws_lambda_function" "email_alert" {
  function_name    = "soar-email-alert"
  role             = aws_iam_role.lambda_execution_role.arn
  runtime          = "python3.9"
  handler          = "email_alert.lambda_handler"
  filename         = "email_alert.zip"
  source_code_hash = filebase64sha256("email_alert.zip")

  environment {
    variables = {
      SNS_TOPIC_ARN = aws_sns_topic.security_alerts.arn
    }
  }

  timeout = 10
}

# S3 Bucket
resource "aws_s3_bucket" "security_logs" {
  bucket = "${var.project}-security-logs"
}

resource "aws_lambda_function" "log_to_s3" {
  function_name    = "soar-log-to-s3"
  role             = aws_iam_role.lambda_execution_role.arn
  runtime          = "python3.9"
  handler          = "log_to_s3.lambda_handler"
  filename         = "log_to_s3.zip"
  source_code_hash = filebase64sha256("log_to_s3.zip")

  environment {
    variables = {
      S3_BUCKET_NAME = aws_s3_bucket.security_logs.bucket
    }
  }

  timeout = 10
}

# SNS Topic

resource "aws_sns_topic" "security_alerts" {
  name = "soar-security-alerts"
}

resource "aws_sns_topic_subscription" "email" {
  topic_arn = aws_sns_topic.security_alerts.arn
  protocol  = "email"
  endpoint  = var.security_email
}


# IAM Role
resource "aws_iam_role" "lambda_execution_role" {
  name = "soar-lambda-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17",
    Statement = [{
      Action = "sts:AssumeRole",
      Effect = "Allow",
      Principal = {
        Service = "lambda.amazonaws.com"
      }
    }]
  })
}

resource "aws_iam_role_policy" "lambda_policy" {
  name = "soar-lambda-policy"
  role = aws_iam_role.lambda_execution_role.id
  policy = jsonencode({
    Version = "2012-10-17",
    Statement = [
      # CloudWatch Logs for all Lambdas
      {
        Effect = "Allow",
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ],
        Resource = "*"
      },
      # Rule engine consumes SQS
      {
        Effect = "Allow",
        Action = [
          "sqs:ReceiveMessage",
          "sqs:DeleteMessage",
          "sqs:GetQueueAttributes"
        ],
        Resource = aws_sqs_queue.soar_queue.arn
      },
      # Email action publishes to SNS
      {
        Effect   = "Allow",
        Action   = ["sns:Publish"],
        Resource = aws_sns_topic.security_alerts.arn
      },
      # Log action writes to S3
      {
        Effect   = "Allow",
        Action   = ["s3:PutObject"],
        Resource = "${aws_s3_bucket.security_logs.arn}/*"
      },
      # Rule engine invokes the worker Lambdas
      {
        Effect = "Allow",
        Action = ["lambda:InvokeFunction"],
        Resource = [
          aws_lambda_function.email_alert.arn,
          aws_lambda_function.log_to_s3.arn
        ]
      }
    ]
  })
}
