resource "aws_iam_role" "lambda_asg_attach" {
	name = "lambda-asg-attach-role"
	assume_role_policy = jsonencode({
		Version = "2012-10-17"
		Statement = [{
			Effect = "Allow"
			Principal = { Service = "lambda.amazonaws.com" }
			Action = "sts:AssumeRole"
		}]
	})
}

resource "aws_iam_role_policy" "lambda_asg_attach_policy" {
	name = "lambda-asg-attach-policy"
	role = aws_iam_role.lambda_asg_attach.id
	policy = jsonencode({
		Version = "2012-10-17",
		Statement = [
			{
				Effect = "Allow",
				Action = [
					"ec2:AttachVolume",
					"ec2:AssociateAddress"
				],
				Resource = "*"
			}
		]
	})
}

data "archive_file" "lambda_asg_attach" {
	type        = "zip"
	source_file = "${path.module}/lambda_asg_attach.py"
	output_path = "${path.module}/lambda_asg_attach.zip"
}

resource "aws_lambda_function" "asg_attach" {
	filename         = data.archive_file.lambda_asg_attach.output_path
	function_name    = "asg-attach-ebs-eip"
	role             = aws_iam_role.lambda_asg_attach.arn
	handler          = "lambda_asg_attach.lambda_handler"
	runtime          = "python3.12"
	timeout          = 60
	environment {
		variables = {
			EBS_VOLUME_ID     = aws_ebs_volume.grafana.id
			EIP_ALLOCATION_ID = aws_eip.grafana.allocation_id
		}
	}
	depends_on = [aws_iam_role_policy.lambda_asg_attach_policy]
}

resource "aws_cloudwatch_event_rule" "asg_launch" {
	name        = "asg-launch-ec2"
	event_pattern = jsonencode({
		source = ["aws.autoscaling"],
		"detail-type" = ["EC2 Instance Launch Successful"],
		detail = { AutoScalingGroupName = [aws_autoscaling_group.grafana_asg.name] }
	})
}

resource "aws_cloudwatch_event_target" "asg_launch_lambda" {
	rule      = aws_cloudwatch_event_rule.asg_launch.name
	target_id = "asg-attach-ebs-eip"
	arn       = aws_lambda_function.asg_attach.arn
}

resource "aws_lambda_permission" "allow_events" {
	statement_id  = "AllowExecutionFromCloudWatch"
	action        = "lambda:InvokeFunction"
	function_name = aws_lambda_function.asg_attach.function_name
	principal     = "events.amazonaws.com"
	source_arn    = aws_cloudwatch_event_rule.asg_launch.arn
}
resource "aws_autoscaling_group" "grafana_asg" {
	name                      = "grafana-asg"
	max_size                  = 1
	min_size                  = 1
	desired_capacity          = 1
	vpc_zone_identifier       = [module.vpc.public_subnets[0]]
	health_check_type         = "EC2"
	health_check_grace_period = 300
	launch_template {
		id      = aws_launch_template.grafana.id
		version = "$Latest"
	}
	tag {
		key                 = "Name"
		value               = "grafana-ec2"
		propagate_at_launch = true
	}
	lifecycle {
		create_before_destroy = true
	}
}
resource "aws_instance" "grafana" {
	ami                         = data.aws_ami.amazon_linux.id
	instance_type               = var.instance_type
	subnet_id                   = module.vpc.public_subnets[0]
	vpc_security_group_ids      = [aws_security_group.grafana.id]
	key_name                    = var.key_name
	user_data                   = file("${path.module}/user_data.sh")
	associate_public_ip_address = true

	root_block_device {
		volume_size = 8
		volume_type = "gp3"
	}

	tags = {
		Name = "grafana-ec2"
	}
}

resource "aws_volume_attachment" "grafana_ebs" {
	device_name = "/dev/xvdf"
	volume_id   = aws_ebs_volume.grafana.id
	instance_id = aws_instance.grafana.id
	force_detach = true
}
