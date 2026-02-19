# Terraform Infrastructure

This directory contains Terraform configuration to provision the AWS infrastructure required for the Swimlane DevOps practical, including:

- **VPC** with multi-AZ public and private subnets
- **EKS Cluster** with managed node groups
- **AWS Load Balancer Controller** for ALB Ingress support
- **ECR Repository** for storing Docker images

## Architecture

The Terraform configuration is organized into modules:

- `modules/vpc/` - VPC with public/private subnets across 3 availability zones
- `modules/eks/` - EKS cluster with managed node groups and EBS CSI driver
- `modules/alb-controller/` - AWS Load Balancer Controller installation
- `modules/ecr/` - ECR repository for application images

## Prerequisites

- AWS CLI configured with appropriate credentials
- Terraform >= 1.0
- `kubectl` (for post-deployment verification)
- `helm` (for ALB controller installation)

## Configuration

### Variables

Create or edit `terraform.tfvars` with your values:

```hcl
region          = "ap-south-1"
cluster_name    = "swimlane-devops"
vpc_name        = "swimlane-vpc"
cluster_version = "1.32"
ecr_repo_name   = "swimlane-application"
```

### Required Variables

- `region` - AWS region for resources (default: `ap-south-1`)
- `cluster_name` - Name for the EKS cluster
- `vpc_name` - Name for the VPC
- `cluster_version` - Kubernetes version for EKS
- `ecr_repo_name` - Name for the ECR repository

## Usage

### Initialize Terraform

```sh
terraform init
```

This will download the required providers and modules:
- `terraform-aws-modules/vpc/aws`
- `terraform-aws-modules/eks/aws`
- `terraform-aws-modules/iam/aws`

### Plan Changes

```sh
terraform plan
```

Review the planned changes before applying.

### Apply Infrastructure

```sh
terraform apply
```

This will create:
1. VPC with public/private subnets in 3 AZs
2. EKS cluster with managed node group (1-3 nodes, t3.small instances)
3. ECR repository with image scanning enabled
4. AWS Load Balancer Controller via Helm release
5. IAM roles and policies for EKS and ALB controller

**Note:** The EKS cluster creation typically takes 10-15 minutes.

### Configure kubectl

After the cluster is created, configure kubectl:

```sh
aws eks update-kubeconfig --name <cluster_name> --region <region>
```

Example:
```sh
aws eks update-kubeconfig --name swimlane-devops --region ap-south-1
```

Verify cluster access:
```sh
kubectl get nodes
```

### Outputs

After applying, Terraform outputs include:

- `cluster_endpoint` - EKS cluster API endpoint
- `cluster_name` - Kubernetes cluster name
- `cluster_security_group_id` - Security group ID for the cluster
- `alb_controller_role_arn` - IAM role ARN for ALB controller

View outputs:
```sh
terraform output
```

## Infrastructure Details

### VPC Module

- **CIDR**: `10.0.0.0/16`
- **Public Subnets**: `10.0.4.0/24`, `10.0.5.0/24`, `10.0.6.0/24` (across 3 AZs)
- **Private Subnets**: `10.0.1.0/24`, `10.0.2.0/24`, `10.0.3.0/24` (across 3 AZs)
- **NAT Gateway**: Single NAT gateway (can be changed to multi-AZ for HA)
- **DNS**: Hostnames enabled

### EKS Module

- **Node Group**: Managed node group with auto-scaling (min: 1, max: 3, desired: 2)
- **Instance Type**: `t3.small`
- **AMI**: Amazon Linux 2 (AL2_x86_64)
- **Addons**: EBS CSI driver for persistent volumes
- **IAM**: Node group has ECR read-only access

### ECR Module

- **Image Scanning**: Enabled on push
- **Tag Mutability**: Immutable
- **Encryption**: AES256

### ALB Controller

- Installed via Helm chart in `kube-system` namespace
- Uses IRSA (IAM Roles for Service Accounts) for secure AWS API access
- Required for ALB Ingress resources

## Cleanup

To destroy all resources:

```sh
terraform destroy
```

**Warning:** This will delete the EKS cluster, VPC, and all associated resources. Ensure you have backups of any important data.

## Troubleshooting

### EKS Cluster Not Accessible

- Verify AWS credentials: `aws sts get-caller-identity`
- Check cluster status: `aws eks describe-cluster --name <cluster_name> --region <region>`
- Re-run kubeconfig update: `aws eks update-kubeconfig --name <cluster_name> --region <region>`

### ALB Controller Not Working

- Check pod status: `kubectl get pods -n kube-system | grep aws-load-balancer-controller`
- Verify IAM role: `kubectl describe sa aws-load-balancer-controller -n kube-system`
- Check logs: `kubectl logs -n kube-system -l app.kubernetes.io/name=aws-load-balancer-controller`

### Node Group Not Scaling

- Check node group status: `aws eks describe-nodegroup --cluster-name <cluster_name> --nodegroup-name node-group-1`
- Verify instance limits in AWS account
- Check CloudWatch logs for node group events

## Security Considerations

- EKS cluster endpoint has public access enabled (can be restricted to specific IPs)
- Node groups are in private subnets
- ECR repository uses encryption at rest
- ALB controller uses IRSA for least-privilege access
- EBS CSI driver uses IRSA for secure volume operations

## Cost Optimization

- Single NAT gateway (can be increased for HA but increases cost)
- Managed node group auto-scales down to 1 node when not in use
- Consider using Spot instances for non-production workloads
- Monitor EKS control plane costs (fixed monthly fee)
