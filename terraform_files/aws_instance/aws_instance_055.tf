
# ----------------------------
# Target Group (instance mode)
# ----------------------------
resource "aws_lb_target_group" "web_tg" {
  name        = "${var.name_prefix}-tg"
  port        = 80
  protocol    = "HTTP"
  vpc_id      = aws_vpc.main.id
  target_type = "instance"

  # Health check for Apache on "/"
  health_check {
    healthy_threshold   = 2
    unhealthy_threshold = 2
    timeout             = 5
    interval            = 15
    path                = "/"
    matcher             = "200"
    protocol            = "HTTP"
    port                = "traffic-port"
  }

  tags = {
    Name = "${var.name_prefix}-tg"
  }
}

# ----------------------------
# Register EC2 instances to TG
# ----------------------------
resource "aws_lb_target_group_attachment" "web1_attach" {
  target_group_arn = aws_lb_target_group.web_tg.arn
  target_id        = aws_instance.web-1.id
  port             = 80

  depends_on = [
    aws_instance.web-1
  ]
}

resource "aws_lb_target_group_attachment" "web2_attach" {
  target_group_arn = aws_lb_target_group.web_tg.arn
  target_id        = aws_instance.web-2.id
  port             = 80

  depends_on = [
    aws_instance.web-2
  ]
}