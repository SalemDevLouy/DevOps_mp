#############################################
# EKS (Native resources only) - Learner Lab
#
# Mandatory constraints (AWS Learner Lab):
# - Do NOT use terraform-aws-modules/eks (or any EKS modules)
# - Do NOT create/modify any IAM resources (aws_iam_*)
# - Do NOT use any IAM data sources (data.aws_iam_*)
# - No IRSA / no OIDC
#
# We only reference pre-created Lab roles by ARN.
#############################################

locals {
  # Provided by you / the lab. Hardcoded per requirement.
  eks_cluster_role_arn = "arn:aws:iam::715510361652:role/c191399a4934151l13356668t1w715510-LabEksClusterRole-dkFuT9R6LjFv"
  eks_node_role_arn    = "arn:aws:iam::715510361652:role/c191399a4934151l13356668t1w715510361-LabEksNodeRole-75X88aELlQif"
}

resource "aws_eks_cluster" "this" {
  name     = var.cluster_name
  version  = "1.29"
  role_arn = local.eks_cluster_role_arn

  vpc_config {
    subnet_ids              = aws_subnet.private[*].id
    security_group_ids      = [aws_security_group.eks_cluster.id]
    # Access from your local machine requires the public endpoint.
    # With private-only endpoint, kubectl would need network access into the VPC (VPN/bastion),
    # which we don't have in Learner Lab.
    endpoint_private_access = false
    endpoint_public_access  = true
  }

  # EKS Auto Mode: not configured/enabled.

  tags = var.common_tags
}

resource "aws_eks_node_group" "default" {
  cluster_name    = aws_eks_cluster.this.name
  node_group_name = "default"
  node_role_arn   = local.eks_node_role_arn

  subnet_ids     = aws_subnet.private[*].id
  instance_types = var.node_instance_types

  scaling_config {
    desired_size = var.node_desired_size
    min_size     = var.node_min_size
    max_size     = var.node_max_size
  }

  ami_type = "AL2_x86_64"

  tags = var.common_tags
}