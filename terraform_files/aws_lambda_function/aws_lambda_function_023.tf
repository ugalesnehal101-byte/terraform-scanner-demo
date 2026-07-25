# Create an SNS topic
resource "aws_sns_topic" "user_verification" {
  name              = "user-verification-topic"
  kms_master_key_id = aws_kms_key.secrets_kms_key.arn
}

resource "aws_sns_topic_subscription" "lambda_sns_subscription" {
  topic_arn = aws_sns_topic.user_verification.arn
  protocol  = "lambda"
  endpoint  = aws_lambda_function.sns_lambda_function.arn
}

# Allow SNS to invoke the Lambda function
resource "aws_lambda_permission" "allow_sns_invoke_lambda" {
  statement_id  = "AllowSNSToInvokeLambda"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.sns_lambda_function.function_name
  principal     = "sns.amazonaws.com"
  source_arn    = aws_sns_topic.user_verification.arn
}


# Output the SNS topic ARN for use in the application
output "sns_topic_arn" {
  value = aws_sns_topic.user_verification.arn
}
