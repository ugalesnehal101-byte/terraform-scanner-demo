###############################################################################
# AWS DMS — full-load + CDC da origem (não-encriptada) p/ destino (encriptado)
#
# EFÊMERO: existe só durante a migração. Ligue com enable_dms=true; depois do
# cutover, rode `terraform apply -var="enable_dms=false"` para destruir TODA a
# stack DMS (para de cobrar) sem tocar no RDS encriptado permanente.
###############################################################################

locals {
  dms_count = var.enable_dms ? 1 : 0
}

# ---- IAM role exigida pelo DMS (criada uma vez por conta) -----------------
# Se já existir na conta (dms-vpc-role), importe em vez de criar.
data "aws_iam_policy_document" "dms_assume" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["dms.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "dms_vpc_role" {
  count              = local.dms_count
  name               = "dms-vpc-role"
  assume_role_policy = data.aws_iam_policy_document.dms_assume.json
  tags               = { Name = "dms-vpc-role" }
}

resource "aws_iam_role_policy_attachment" "dms_vpc_role" {
  count      = local.dms_count
  role       = aws_iam_role.dms_vpc_role[0].name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonDMSVPCManagementRole"
}

# ---- Security group da replication instance ------------------------------
resource "aws_security_group" "dms" {
  count       = local.dms_count
  name        = "${var.name_prefix}-dms-sg"
  description = "DMS replication instance do RDS"
  vpc_id      = var.vpc_id

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "${var.name_prefix}-dms-sg" }
}

# DMS -> RDS de ORIGEM (libera no SG da origem).
resource "aws_security_group_rule" "dms_to_source" {
  count                    = local.dms_count
  type                     = "ingress"
  from_port                = var.source_db_port
  to_port                  = var.source_db_port
  protocol                 = "tcp"
  security_group_id        = var.source_security_group_id
  source_security_group_id = aws_security_group.dms[0].id
}

# ---- Subnet group + replication instance ---------------------------------
resource "aws_dms_replication_subnet_group" "this" {
  count                                = local.dms_count
  replication_subnet_group_id          = "${var.name_prefix}-dms-subnet-group"
  replication_subnet_group_description = "Subnets do DMS para migração RDS app"
  subnet_ids                           = var.db_subnet_ids

  depends_on = [aws_iam_role_policy_attachment.dms_vpc_role]
}

resource "aws_dms_replication_instance" "this" {
  count                       = local.dms_count
  replication_instance_id     = "${var.name_prefix}-dms"
  replication_instance_class  = var.dms_replication_instance_class
  allocated_storage           = 100
  engine_version              = "3.5.2"
  multi_az                    = true
  publicly_accessible         = false
  auto_minor_version_upgrade  = true
  replication_subnet_group_id = aws_dms_replication_subnet_group.this[0].replication_subnet_group_id
  vpc_security_group_ids      = [aws_security_group.dms[0].id]

  tags = { Name = "${var.name_prefix}-dms" }
}

# ---- Endpoints -----------------------------------------------------------
resource "aws_dms_endpoint" "source" {
  count         = local.dms_count
  endpoint_id   = "${var.name_prefix}-source"
  endpoint_type = "source"
  engine_name   = "mysql"
  server_name   = var.source_db_endpoint
  port          = var.source_db_port
  username      = var.dms_source_username
  password      = var.dms_source_password
  ssl_mode      = "require"
}

resource "aws_dms_endpoint" "target" {
  count         = local.dms_count
  endpoint_id   = "${var.name_prefix}-target"
  endpoint_type = "target"
  engine_name   = "mysql"
  server_name   = aws_db_instance.encrypted.address
  port          = 3306
  username      = var.dms_target_username
  password      = var.dms_target_password
  ssl_mode      = "require"
}

# ---- Task: full-load + CDC contínuo --------------------------------------
resource "aws_dms_replication_task" "this" {
  count                    = local.dms_count
  replication_task_id      = "${var.name_prefix}-full-load-and-cdc"
  migration_type           = "full-load-and-cdc"
  replication_instance_arn = aws_dms_replication_instance.this[0].replication_instance_arn
  source_endpoint_arn      = aws_dms_endpoint.source[0].endpoint_arn
  target_endpoint_arn      = aws_dms_endpoint.target[0].endpoint_arn

  # Migra todos os schemas/tabelas. Restrinja se necessário.
  table_mappings = jsonencode({
    rules = [
      {
        "rule-type"      = "selection"
        "rule-id"        = "1"
        "rule-name"      = "select-all"
        "object-locator" = { "schema-name" = "%", "table-name" = "%" }
        "rule-action"    = "include"
      }
    ]
  })

  replication_task_settings = jsonencode({
    TargetMetadata = {
      SupportLobs        = true
      FullLobMode        = false
      LimitedSizeLobMode = true
      LobMaxSize         = 64
    }
    FullLoadSettings = {
      # Schema já veio do snapshot encriptado (rds.tf); o DMS trunca e recarrega
      # os dados de forma consistente, depois entra em CDC (padrão AWS Guidance).
      TargetTablePrepMode             = "TRUNCATE_BEFORE_LOAD"
      CreatePkAfterFullLoad           = false
      StopTaskCachedChangesApplied    = false
      StopTaskCachedChangesNotApplied = false
      MaxFullLoadSubTasks             = 8
      TransactionConsistencyTimeout   = 600
      CommitRate                      = 10000
    }
    # Validação de dados (compara origem x destino linha a linha).
    ValidationSettings = {
      EnableValidation = true
      ThreadCount      = 5
    }
    Logging = {
      EnableLogging = true
    }
  })

  # A task é criada parada por padrão neste fluxo; inicie pelo console/CLI após
  # revisar tudo, ou descomente para iniciar no apply:
  # start_replication_task = true

  tags = { Name = "${var.name_prefix}-full-load-and-cdc" }
}
