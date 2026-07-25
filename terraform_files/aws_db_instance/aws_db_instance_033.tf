resource "aws_secretsmanager_secret" "secret" {
  name = "photoshare/db/credential"
  description = "Database credentials for PhotoSharing App"
  kms_key_id = aws_kms_key.manage_secrets.key_id
}

resource "aws_secretsmanager_secret_version" "photoshare_db_version" {
  secret_id = aws_secretsmanager_secret.secret.id
  secret_string = jsonencode({
    username = var.db_username
    password = var.db_password
    engine = "mysql"
    host = aws_db_instance.db_instance.address
    port = aws_db_instance.db_instance.port
    dbname = aws_db_instance.db_instance.db_name
    encryption_key_id = aws_kms_alias.manage_secrets_alias.target_key_id

  })
}