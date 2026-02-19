terraform {
  backend "s3" {
    bucket         = "swimlane-jayvardhan-devops" 
    key            = "swimlane/terraform.tfstate"
    region         = "ap-south-1"
    encrypt        = true
  }

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.47.0"
    }

  }

  required_version = "~> 1.10"
}

