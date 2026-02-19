
data "aws_eks_cluster_auth" "cluster" {
  name = var.cluster_name
}


resource "helm_release" "alb_controller" {
  name       = "aws-load-balancer-controller"
  repository = "https://aws.github.io/eks-charts"
  chart      = "aws-load-balancer-controller"
  namespace  = "kube-system"

  set = [{
    name  = "clusterName"
    value = var.cluster_name
  },

  {
    name  = "serviceAccount.create"
    value = "false"
  },
  {
    name  = "serviceAccount.name"
    value = kubernetes_service_account_v1.alb_controller.metadata[0].name
  },
  {
    name  = "region"
    value = var.region
  },
  {
    name  = "vpcId"
    value = var.vpc_id
  }
  ]
}

