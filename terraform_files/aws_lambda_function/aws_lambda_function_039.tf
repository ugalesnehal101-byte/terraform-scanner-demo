########################################
# RDS Subnet Group (Private Subnets)
########################################

locals {
  private_subnet_ids = [for subnet in aws_subnet.private : subnet.id]
}

resource "aws_db_subnet_group" "db_subnet_group" {
  name        = "${var.project_name}-${var.environment}-db-subnet-group"
  description = "Private subnet group for ${var.project_name} ${var.environment} PostgreSQL RDS"
  subnet_ids  = local.private_subnet_ids

  tags = {
    Name        = "${var.project_name}-${var.environment}-db-subnet-group"
    Project     = var.project_name
    Environment = var.environment
  }
}

########################################
# Generate Secure Random Password
########################################

resource "random_password" "db_master_password" {
  length           = 16
  special          = true
  override_special = "!#%^*-_=+"
}
resource "random_string" "emailsuffix" {
  length  = 6
  upper   = false
  special = false
}

########################################
# Store Password in AWS Secrets Manager (Encrypted with KMS)
########################################

resource "aws_secretsmanager_secret" "rds_master_secret" {
  name        = "${var.project_name}-${var.environment}-rds-master-password-${random_string.emailsuffix.result}"
  description = "Auto-generated master password for ${var.environment} RDS PostgreSQL instance"
  kms_key_id  = aws_kms_key.secrets_key.arn

  tags = {
    Name        = "${var.project_name}-${var.environment}-rds-master-secret"
    Environment = var.environment
    Project     = var.project_name
  }
}

resource "aws_secretsmanager_secret_version" "rds_master_secret_value" {
  secret_id     = aws_secretsmanager_secret.rds_master_secret.id
  secret_string = random_password.db_master_password.result
}

########################################
# RDS PostgreSQL Instance
########################################

resource "aws_db_instance" "postgres_db" {
  identifier        = "${var.project_name}-${var.environment}-postgres"
  engine            = "postgres"
  engine_version    = "16.3"
  instance_class    = "db.t3.micro"
  allocated_storage = 20
  storage_encrypted = true
  kms_key_id        = aws_kms_key.rds_key.arn
  multi_az          = false

  db_name  = "csye6225"
  username = "csye6225"
  password = random_password.db_master_password.result

  publicly_accessible = false
  skip_final_snapshot = true
  deletion_protection = false

  # Networking & Security
  vpc_security_group_ids = [aws_security_group.db_sg.id]
  db_subnet_group_name   = aws_db_subnet_group.db_subnet_group.name
  parameter_group_name   = aws_db_parameter_group.postgres_params.name

  # Backup & Maintenance
  backup_retention_period = 7
  backup_window           = "03:00-04:00"

  tags = {
    Name        = "${var.project_name}-${var.environment}-rds"
    Project     = var.project_name
    Environment = var.environment
  }

  depends_on = [
    aws_kms_key.rds_key,
    aws_kms_key.secrets_key,
    aws_secretsmanager_secret_version.rds_master_secret_value
  ]
}

########################################
# Optional: Future RDS Secret Rotation (not required)
# resource "aws_secretsmanager_secret_rotation" "rds_secret_rotation" {
#   secret_id = aws_secretsmanager_secret.rds_master_secret.id
#   rotation_lambda_arn = aws_lambda_function.db_rotation_lambda.arn
#   rotation_rules {
#     automatically_after_days = 90
#   }
# }
########################################

########################################
# Outputs
########################################

output "rds_secret_arn" {
  description = "Secrets Manager ARN containing the RDS master password"
  value       = aws_secretsmanager_secret.rds_master_secret.arn
}

output "rds_kms_key_arn" {
  description = "KMS key ARN used for RDS encryption"
  value       = aws_kms_key.rds_key.arn
}
