resource "aws_s3_bucket" "origin" {
  bucket        = "${var.project}-${var.environment}-redirect-${var.name}"
  force_destroy = true
}

resource "aws_cloudfront_origin_access_control" "origin" {
  name                              = "${var.project}-${var.environment}-redirect-${var.name}"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

resource "aws_cloudfront_distribution" "redirect" {
  enabled         = true
  is_ipv6_enabled = true
  aliases         = var.aliases
  price_class     = "PriceClass_100"
  comment         = "Redirect to ${var.redirect_to}"

  origin {
    domain_name              = aws_s3_bucket.origin.bucket_regional_domain_name
    origin_id                = "s3-origin"
    origin_access_control_id = aws_cloudfront_origin_access_control.origin.id
  }

  default_cache_behavior {
    allowed_methods        = ["GET", "HEAD"]
    cached_methods         = ["GET", "HEAD"]
    target_origin_id       = "s3-origin"
    viewer_protocol_policy = "redirect-to-https"
    compress               = true
    min_ttl                = 2678400
    default_ttl            = 2678400
    max_ttl                = 2678400

    forwarded_values {
      query_string = true
      cookies { forward = "none" }
    }

    function_association {
      event_type   = "viewer-request"
      function_arn = aws_cloudfront_function.redirect.arn
    }
  }

  restrictions {
    geo_restriction { restriction_type = "none" }
  }

  viewer_certificate {
    acm_certificate_arn      = var.acm_certificate_arn
    ssl_support_method       = "sni-only"
    minimum_protocol_version = "TLSv1.2_2021"
  }

  tags = {
    Name = "${var.project}-${var.environment}-redirect-${var.name}"
  }
}