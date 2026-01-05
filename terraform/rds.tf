# Amazon RDS Configuration for E-Commerce Application

# DB Subnet Group
resource "aws_db_subnet_group" "main" {
  # Learner Lab often has existing subnet groups; using a new name avoids "already exists" errors.
  name       = "${var.project_name}-db-subnet-group-v2"
  subnet_ids = aws_subnet.private[*].id

  tags = merge(var.common_tags, {
    Name = "${var.project_name}-db-subnet-group-v2"
  })
}

# RDS Instance
resource "aws_db_instance" "main" {
  identifier = "${var.project_name}-db"

  # Engine configuration
  engine                = var.db_engine
  engine_version        = var.db_engine_version
  instance_class        = var.db_instance_class
  allocated_storage     = var.db_allocated_storage
  max_allocated_storage = 100

  # Database configuration
  db_name  = var.db_name
  username = var.db_username
  password = var.db_password

  # Network configuration
  db_subnet_group_name   = aws_db_subnet_group.main.name
  vpc_security_group_ids = [aws_security_group.rds.id]
  publicly_accessible    = false
  multi_az               = false # Set to true for production

  # Backup configuration
  backup_retention_period = 7
  backup_window           = "03:00-04:00"
  maintenance_window      = "Mon:04:00-Mon:05:00"

  # Storage configuration
  storage_type      = "gp3"
  storage_encrypted = true

  # Other settings
  skip_final_snapshot = true  # Set to false for production
  deletion_protection = false # Set to true for production

  # Performance Insights (optional)
  performance_insights_enabled = false

  # Parameter group
  parameter_group_name = aws_db_parameter_group.main.name

  tags = merge(var.common_tags, {
    Name = "${var.project_name}-rds"
  })
}

# DB Parameter Group
resource "aws_db_parameter_group" "main" {
  name   = "${var.project_name}-db-params"
  family = "mysql8.0"

  parameter {
    name  = "character_set_server"
    value = "utf8mb4"
  }

  parameter {
    name  = "character_set_client"
    value = "utf8mb4"
  }

  tags = var.common_tags
}

# Store DB credentials in AWS Secrets Manager
resource "aws_secretsmanager_secret" "db_credentials" {
  name = "${var.project_name}-db-credentials-v2"
  tags = var.common_tags
}

resource "aws_secretsmanager_secret_version" "db_credentials" {
  secret_id = aws_secretsmanager_secret.db_credentials.id
  secret_string = jsonencode({
    username = var.db_username
    password = var.db_password
    host     = aws_db_instance.main.endpoint
    port     = 3306
    dbname   = var.db_name
  })
}
