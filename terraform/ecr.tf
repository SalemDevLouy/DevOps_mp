# Amazon ECR Repositories for E-Commerce Microservices

# ECR Repository for Frontend
resource "aws_ecr_repository" "frontend" {
  name                 = "${var.project_name}/frontend"
  image_tag_mutability = "MUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }

  tags = merge(var.common_tags, {
    Name = "${var.project_name}-frontend"
  })
}

# ECR Repository for User Service
resource "aws_ecr_repository" "user_service" {
  name                 = "${var.project_name}/user-service"
  image_tag_mutability = "MUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }

  tags = merge(var.common_tags, {
    Name = "${var.project_name}-user-service"
  })
}

# ECR Repository for Product Service
resource "aws_ecr_repository" "product_service" {
  name                 = "${var.project_name}/product-service"
  image_tag_mutability = "MUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }

  tags = merge(var.common_tags, {
    Name = "${var.project_name}-product-service"
  })
}

# ECR Repository for Cart Service
resource "aws_ecr_repository" "cart_service" {
  name                 = "${var.project_name}/cart-service"
  image_tag_mutability = "MUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }

  tags = merge(var.common_tags, {
    Name = "${var.project_name}-cart-service"
  })
}

# ECR Lifecycle Policy (apply to all repositories)
resource "aws_ecr_lifecycle_policy" "cleanup" {
  for_each = {
    frontend        = aws_ecr_repository.frontend.name
    user_service    = aws_ecr_repository.user_service.name
    product_service = aws_ecr_repository.product_service.name
    cart_service    = aws_ecr_repository.cart_service.name
  }

  repository = each.value

  policy = jsonencode({
    rules = [
      {
        rulePriority = 1
        description  = "Keep last 10 images"
        selection = {
          tagStatus   = "any"
          countType   = "imageCountMoreThan"
          countNumber = 10
        }
        action = {
          type = "expire"
        }
      }
    ]
  })
}
