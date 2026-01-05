terraform {
  required_version = ">= 1.0.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.23.0"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = ">= 2.20.0"
    }
    helm = {
      source  = "hashicorp/helm"
      version = ">= 2.10.0"
    }
  }
}

# NOTE: If you still see Terraform installing providers like `cloudinit`,
# it's coming from the *existing state* (previous EKS module resources), not from this configuration.
# Once you apply the destroy plan for old module resources, it disappears.

# AWS Provider - Uses credentials from AWS Learner Lab
provider "aws" {
  region = var.aws_region

  # For AWS Learner Lab, credentials are automatically configured
  # via environment variables or ~/.aws/credentials
}

# These providers are kept (as required) but will only work *after* the cluster exists.
# We configure them using the EKS cluster endpoint and certificate.
provider "kubernetes" {
  host                   = aws_eks_cluster.this.endpoint
  cluster_ca_certificate = base64decode(aws_eks_cluster.this.certificate_authority[0].data)

  exec {
    api_version = "client.authentication.k8s.io/v1beta1"
    command     = "aws"
    args        = ["eks", "get-token", "--region", var.aws_region, "--cluster-name", aws_eks_cluster.this.name]
  }
}

provider "helm" {
  # Intentionally left without an explicit kubernetes{} block.
  # In Learner Lab, it's common to rely on KUBECONFIG after the cluster is created.
}
