# ---------------------------
# IoT THINGS (MULTI-RSU)
# ---------------------------

resource "aws_iot_thing" "vehicle_sim" {
  count = var.rsu_count

  name = "${local.name_prefix}-vehicle-sim-${count.index}" # unique identity for each RSU device
}

resource "aws_iot_certificate" "vehicle_cert" {
  count  = var.rsu_count
  active = true # generates X.509 certificate for mTLS authentication
}

resource "aws_iot_thing_principal_attachment" "attach_cert" {
  count = var.rsu_count

  thing     = aws_iot_thing.vehicle_sim[count.index].name
  principal = aws_iot_certificate.vehicle_cert[count.index].arn
}

# ---------------------------
# IoT POLICY
# ---------------------------

resource "aws_iot_policy" "vehicle_policy" {
  name = "${local.name_prefix}-vehicle-policy"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [

      {
        Effect   = "Allow"
        Action   = ["iot:Connect"]
        Resource = "*"
      },

      {
        Effect   = "Allow"
        Action   = ["iot:Publish"]
        Resource = "arn:aws:iot:${var.aws_region}:*:topic/${var.iot_topic}"
      },

      {
        Effect   = "Allow"
        Action   = ["iot:Subscribe"]
        Resource = "arn:aws:iot:${var.aws_region}:*:topicfilter/${var.iot_topic}"
      },

      {
        Effect   = "Allow"
        Action   = ["iot:Receive"]
        Resource = "arn:aws:iot:${var.aws_region}:*:topic/${var.iot_topic}"
      }

    ]
  })
}

resource "aws_iot_policy_attachment" "vehicle_attach" {
  count = var.rsu_count

  policy = aws_iot_policy.vehicle_policy.name
  target = aws_iot_certificate.vehicle_cert[count.index].arn
}

# ---------------------------
# IoT RULE
# ---------------------------

resource "aws_iot_topic_rule" "telemetry_rule" {
  name        = "rsu_sec_telemetry_rule"
  enabled     = true
  sql         = "SELECT * FROM '${var.iot_topic}'"
  sql_version = "2016-03-23"

  lambda {
    function_arn = aws_lambda_function.rsu_processor.arn
  }
}