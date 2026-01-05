# Amazon EKS Cluster Configuration

variable "aws_region" {
  description = "AWS region for resources"
  type        = string
  default     = "us-east-1" # Use the Learner Lab region (existing state is us-east-1)
}

variable "project_name" {
  description = "Name of the project"
  type        = string
  default     = "ecommerce-devops"
}

variable "environment" {
  description = "Environment (dev, staging, prod)"
  type        = string
  default     = "dev"
}

# VPC Variables
variable "vpc_cidr" {
  description = "CIDR block for VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnet_cidrs" {
  description = "CIDR blocks for public subnets"
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24"]
}

variable "private_subnet_cidrs" {
  description = "CIDR blocks for private subnets"
  type        = list(string)
  default     = ["10.0.10.0/24", "10.0.20.0/24"]
}

variable "availability_zones" {
  description = "Availability zones"
  type        = list(string)
  default     = ["us-east-1a", "us-east-1b"]
}

# EKS Variables
variable "cluster_name" {
  description = "Name of the EKS cluster (keep short!)"
  type        = string
  default     = "ecommerce-eks" # قصير لتجنب name_prefix
}

variable "cluster_version" {
  description = "(Not used) Native EKS pins version in eks.tf to satisfy Learner Lab constraints"
  type        = string
  default     = "1.29"
}

variable "node_instance_types" {
  description = "EC2 instance types for EKS nodes"
  type        = list(string)
  default     = ["t3.small"] # صغير للـ Lab
}

variable "node_desired_size" {
  description = "Desired number of worker nodes"
  type        = number
  default     = 1 # صغير للـ Lab
}

variable "node_min_size" {
  description = "Minimum number of worker nodes"
  type        = number
  default     = 1
}

variable "node_max_size" {
  description = "Maximum number of worker nodes"
  type        = number
  default     = 2
}

# RDS Variables
variable "db_instance_class" {
  description = "RDS instance class"
  type        = string
  default     = "db.t3.micro"
}

variable "db_allocated_storage" {
  description = "Allocated storage for RDS (GB)"
  type        = number
  default     = 20
}

variable "db_engine" {
  description = "Database engine"
  type        = string
  default     = "mysql"
}

variable "db_engine_version" {
  description = "Database engine version"
  type        = string
  default     = "8.0"
}

variable "db_name" {
  description = "Name of the database"
  type        = string
  default     = "ecommerce_db"
}

variable "db_username" {
  description = "Master username for RDS"
  type        = string
  default     = "admin"
}

variable "db_password" {
  description = "Master password for RDS"
  type        = string
  sensitive   = true
}

# Docker Hub Variables
variable "dockerhub_username" {
  description = "Docker Hub username for pushing images"
  type        = string
  default     = "salemdevlouy"
}

# Tags
variable "common_tags" {
  description = "Common tags to apply to all resources"
  type        = map(string)
  default = {
    Project     = "E-Commerce-DevOps"
    ManagedBy   = "Terraform"
    Environment = "dev"
  }
}

## Learner Lab restriction:
## - We do not create/modify IAM resources and we do not use IAM data sources.
## - Required Lab role ARNs are referenced directly in `eks.tf`.