resource "aws_lb" "joy" {
    name = var.alb_name
    internal = false
    load_balancer_type = "application"
    security_groups = [aws_security_group.alb_sg.id]
    subnets = data.aws_subnets.public.ids

    idle_timeout = 60

    tags = {
        Environment = "dev"
        Owner = "joy"
    }
}

#############################################
# 2. Listener with FIXED RESPONSE 503
#############################################

resource "aws_lb_listener" "http_listener" {
    load_balancer_arn = aws_lb.joy.arn
    port = 80
    protocol = "HTTP"

    default_action {
        type = "fixed-response"

        fixed_response {
            content_type = "text/plain"
            message_body = "503 Service Unavailable"
            status_code = "503"
        }
    }
}
