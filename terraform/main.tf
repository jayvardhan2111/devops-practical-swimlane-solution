module "vpc" {
  source   = "./modules/vpc"
  vpc_name = var.vpc_name
}

module "eks" {
  source          = "./modules/eks"
  cluster_name    = var.cluster_name
  cluster_version = var.cluster_version
  vpc_id          = module.vpc.vpc_id
  subnet_ids      = module.vpc.private_subnets
}

module "alb_controller" {
  source            = "./modules/alb-controller"
  region            = var.region
  cluster_name      = module.eks.cluster_name
  vpc_id            = module.vpc.vpc_id
  oidc_provider_arn = module.eks.oidc_provider_arn
  oidc_issuer_url   = module.eks.oidc_issuer_url
}

module "ecr" {
  source       = "./modules/ecr"
  ecr_repo_name = var.ecr_repo_name
}

