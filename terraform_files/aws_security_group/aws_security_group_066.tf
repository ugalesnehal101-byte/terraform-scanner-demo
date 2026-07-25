########################################
# Launch Template for Auto Scaling Group
########################################

resource "aws_launch_template" "webapp_lt" {
  name_prefix   = "${var.project_name}-${var.environment}-lt-"
  image_id      = var.custom_ami_id
  instance_type = var.instance_type
  key_name      = var.key_name

  # Attach IAM Instance Profile from iam.tf
  iam_instance_profile {
    name = aws_iam_instance_profile.webapp_instance_profile.name
  }

  # Attach Web App Security Group
  network_interfaces {
    associate_public_ip_address = true # optional: set to false if ALB in public subnet
    security_groups             = [aws_security_group.webapp_sg.id]
  }

  # --- Encrypted Root Volume (KMS Key) ---
  block_device_mappings {
    device_name = "/dev/xvda"

    ebs {
      volume_size           = 20
      volume_type           = "gp3"
      delete_on_termination = true
      encrypted             = true
      kms_key_id            = aws_kms_key.ec2_key.arn
    }
  }

  # --- User Data (Bootstrapping Script) ---
  # user_data = base64encode(<<-EOF
  #  #!/bin/bash
  #   set -euxo pipefail
  #   echo "Starting EC2 user-data script..." >> /var/log/user-data.log

  #   # -----------------------------------
  #   # Install AWS CLI v2, jq, curl, unzip
  #   # -----------------------------------
  #   apt-get update -y
  #   apt-get install -y unzip jq curl amazon-cloudwatch-agent

  #   cd /tmp
  #   curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
  #   unzip -q awscliv2.zip
  #   sudo ./aws/install
  #   aws --version >> /var/log/user-data.log 2>&1

  #   ENV_FILE="/opt/csye6225/webapp/.env"
  #   mkdir -p "$(dirname "$ENV_FILE")"

  #   # --- Securely fetch DB credentials from Secrets Manager ---
  #   DB_SECRET=$(aws secretsmanager get-secret-value \
  #     --secret-id ${aws_secretsmanager_secret.rds_master_secret.arn} \
  #     --region ${var.aws_region} \
  #     --query SecretString --output text)
  #   DB_PASSWORD=$(echo "$DB_SECRET" | jq -r '.password')

  #   # --- Create environment file for the webapp ---
  #   cat > "$ENV_FILE" <<EOL
  #   PORT=${var.app_port}
  #   NODE_ENV=production
  #   DB_NAME=${aws_db_instance.postgres_db.db_name}
  #   DB_USER=${aws_db_instance.postgres_db.username}
  #   DB_PASSWORD=$DB_PASSWORD
  #   DB_HOST=${aws_db_instance.postgres_db.address}
  #   DB_PORT=5432
  #   BCRYPT_SALT_ROUNDS=10
  #   AWS_REGION=${var.aws_region}
  #   S3_BUCKET_NAME=${aws_s3_bucket.webapp_bucket.bucket}
  #   SNS_TOPIC_ARN=${aws_sns_topic.user_signup_topic.arn}
  #   EMAIL_TOKEN_EXPIRY=60
  #   EOL

  #   chown csyeapp:csye6225 "$ENV_FILE" || true
  #   chmod 600 "$ENV_FILE"

  #   echo "[✔] .env file created at $ENV_FILE" >> /var/log/user-data.log

  #   # -----------------------------------
  #   # CloudWatch Agent Configuration
  #   # -----------------------------------
  #   echo "[✔] Configuring CloudWatch Agent..." >> /var/log/user-data.log

  #   sudo /opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl \
  #     -a fetch-config \
  #     -m ec2 \
  #     -c file:/opt/cloudwatch-config.json \
  #     -s

  #   # Restart Node.js webapp service
  #   systemctl restart csye6225-app.service || true
  #   echo "User-data script completed successfully" >> /var/log/user-data.log
  # EOF
  # )
  # --- User Data (Bootstrapping Script) ---
  user_data = base64encode(<<-EOF
    #!/bin/bash
    set -euxo pipefail
    echo "Starting EC2 user-data script..." >> /var/log/user-data.log

    # -----------------------------------
    # Install AWS CLI v2, jq, curl, unzip
    # -----------------------------------
    apt-get update -y
    apt-get install -y unzip jq curl amazon-cloudwatch-agent

    cd /tmp
    curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
    unzip -q awscliv2.zip
    sudo ./aws/install
    aws --version >> /var/log/user-data.log 2>&1

    # -----------------------------------
    # Create environment file
    # -----------------------------------
    ENV_FILE="/opt/csye6225/webapp/.env"
    mkdir -p "$(dirname "$ENV_FILE")"

    # --- Securely fetch DB credentials from Secrets Manager ---
    DB_SECRET=$(aws secretsmanager get-secret-value \
      --secret-id ${aws_secretsmanager_secret.rds_master_secret.arn} \
      --region ${var.aws_region} \
      --query SecretString --output text)
    DB_PASSWORD=$DB_SECRET

    # --- Create .env file for the webapp ---
    cat > "$ENV_FILE" <<EOL
    PORT=${var.app_port}
    NODE_ENV=production
    DB_NAME=${aws_db_instance.postgres_db.db_name}
    DB_USER=${aws_db_instance.postgres_db.username}
    DB_PASSWORD=$DB_PASSWORD
    DB_HOST=${aws_db_instance.postgres_db.address}
    DB_PORT=5432
    BCRYPT_SALT_ROUNDS=10
    AWS_REGION=${var.aws_region}
    S3_BUCKET_NAME=${aws_s3_bucket.webapp_bucket.bucket}
    SNS_TOPIC_ARN=${aws_sns_topic.user_signup_topic.arn}
    EMAIL_TOKEN_EXPIRY=60
    EOL

    chown csyeapp:csye6225 "$ENV_FILE" || true
    chmod 600 "$ENV_FILE"
    echo "[✔] .env file created at $ENV_FILE" >> /var/log/user-data.log

    # -----------------------------------
    # CloudWatch Agent Configuration
    # -----------------------------------
    echo "[✔] Configuring CloudWatch Agent..." >> /var/log/user-data.log

    sudo /opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl \
      -a fetch-config \
      -m ec2 \
      -c file:/opt/cloudwatch-config.json \
      -s

    # Restart Node.js webapp service
    systemctl restart csye6225-app.service || true
    echo "User-data script completed successfully" >> /var/log/user-data.log
  EOF
  )


  tag_specifications {
    resource_type = "instance"
    tags = {
      Name        = "${var.project_name}-${var.environment}-asg-instance"
      Environment = var.environment
      Project     = var.project_name
    }
  }

  lifecycle {
    create_before_destroy = true
  }

  tags = {
    Name        = "${var.project_name}-${var.environment}-lt"
    Environment = var.environment
    Project     = var.project_name
  }
}

########################################
# Auto Scaling Group for Web Application
########################################

resource "aws_autoscaling_group" "webapp_asg" {
  name                      = "${var.project_name}-${var.environment}-asg"
  min_size                  = 3
  max_size                  = 5
  desired_capacity          = 3
  default_cooldown          = 60
  health_check_type         = "EC2"
  health_check_grace_period = 300

  # Automatically use all public subnets created in main.tf
  vpc_zone_identifier = [for subnet in aws_subnet.public : subnet.id]

  launch_template {
    id      = aws_launch_template.webapp_lt.id
    version = "$Latest"
  }

  # Attach the Target Group from the ALB
  target_group_arns = [aws_lb_target_group.webapp_tg.arn]

  # --- Tags to propagate to instances ---
  tag {
    key                 = "Name"
    value               = "${var.project_name}-${var.environment}-asg-instance"
    propagate_at_launch = true
  }

  tag {
    key                 = "Environment"
    value               = var.environment
    propagate_at_launch = true
  }

  tag {
    key                 = "Project"
    value               = var.project_name
    propagate_at_launch = true
  }

  termination_policies = ["OldestInstance"]
  lifecycle {
    create_before_destroy = true
  }
}

# --- Output for reference ---
output "asg_name" {
  description = "Name of the Auto Scaling Group"
  value       = aws_autoscaling_group.webapp_asg.name
}

########################################
# Auto Scaling Policies and CloudWatch Alarms
########################################

# --- Scale Up Policy ---
resource "aws_autoscaling_policy" "scale_up" {
  name                   = "${var.project_name}-${var.environment}-scale-up"
  autoscaling_group_name = aws_autoscaling_group.webapp_asg.name
  adjustment_type        = "ChangeInCapacity"
  scaling_adjustment     = 1
  cooldown               = 60
}

# --- CloudWatch Alarm for Scale Up ---
resource "aws_cloudwatch_metric_alarm" "cpu_high" {
  alarm_name          = "${var.project_name}-${var.environment}-cpu-high"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = 60
  statistic           = "Average"
  threshold           = var.scale_up_threshold
  alarm_description   = "Trigger scale up if CPU > ${var.scale_up_threshold}% for 2 mins"
  alarm_actions       = [aws_autoscaling_policy.scale_up.arn]

  dimensions = {
    AutoScalingGroupName = aws_autoscaling_group.webapp_asg.name
  }
}

# --- Scale Down Policy ---
resource "aws_autoscaling_policy" "scale_down" {
  name                   = "${var.project_name}-${var.environment}-scale-down"
  autoscaling_group_name = aws_autoscaling_group.webapp_asg.name
  adjustment_type        = "ChangeInCapacity"
  scaling_adjustment     = -1
  cooldown               = 60
}

# --- CloudWatch Alarm for Scale Down ---
resource "aws_cloudwatch_metric_alarm" "cpu_low" {
  alarm_name          = "${var.project_name}-${var.environment}-cpu-low"
  comparison_operator = "LessThanThreshold"
  evaluation_periods  = 2
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = 60
  statistic           = "Average"
  threshold           = var.scale_down_threshold
  alarm_description   = "Trigger scale down if CPU < ${var.scale_down_threshold}% for 2 mins"
  alarm_actions       = [aws_autoscaling_policy.scale_down.arn]

  dimensions = {
    AutoScalingGroupName = aws_autoscaling_group.webapp_asg.name
  }
}
