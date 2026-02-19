# Swimlane DevOps Practical – Solution

This repository contains my solution for the Swimlane DevOps practical. It:

- Dockerizes the original Swimlane demo app
- Deploys MongoDB as a container in Kubernetes
- Creates an EKS Kubernetes cluster on AWS using Terraform
- Deploys the application to EKS using Helm
- Eliminates single points of failure where feasible and adds basic security/scalability features

The original application source is under `application_code`, the Kubernetes manifests are under `helm/`, and the infrastructure is under `terraform/`.

**Live application:** [https://www.jayvardhan.cv/](https://www.jayvardhan.cv/) — the app is deployed and running; you can register an account and add articles/records there.

---

## Repository Layout

- `application_code/`
  - Node.js application code from `swimlane/devops-practical`
  - `Dockerfile` for building the application image
- `helm/swimlane-app/`
  - Helm chart for deploying the Swimlane app
  - **See [helm/swimlane-app/README.md](helm/swimlane-app/README.md) for detailed chart documentation**
- `terraform/`
  - Terraform configuration to provision:
    - VPC (multi-AZ, public/private subnets)
    - EKS cluster and managed node group
    - AWS Load Balancer Controller (ALB ingress)
    - ECR repository for the application image
  - **See [terraform/README.md](terraform/README.md) for detailed infrastructure documentation**
- `docs/`
  - **Screenshots** for submission (e.g. `docs/app-with-record.png` – running app with a new record)

---

## Prerequisites

- **AWS**
  - AWS account with permissions for VPC, EKS, IAM, ECR, ACM, ALB, etc.
  - AWS CLI configured (`aws configure`)
- **CLI tools**
  - `terraform` (v1.x+)
  - `kubectl`
  - `helm` v3
  - `docker`

---

## 1. Infrastructure – Creating the Kubernetes Cluster (Terraform)

All infra is under `terraform/`. It uses official community modules for VPC and EKS and wires in Helm/Kubernetes providers.

**📖 For detailed Terraform documentation, see [terraform/README.md](terraform/README.md)**

### Quick Start

1. **Configure variables** - Create or edit `terraform/terraform.tfvars`:

```hcl
region          = "ap-south-1"
cluster_name    = "swimlane-devops"
vpc_name        = "swimlane-vpc"
cluster_version = "1.32"
ecr_repo_name   = "swimlane-application"
```

2. **Initialize and apply**:

```sh
cd terraform
terraform init
terraform plan
terraform apply
```

This creates:
- VPC with public/private subnets across 3 AZs
- EKS cluster with managed node group (auto-scaling 1-3 nodes)
- ECR repository for Docker images
- AWS Load Balancer Controller for ALB Ingress

3. **Configure kubectl**:

```sh
aws eks update-kubeconfig --name <cluster_name> --region <region>
kubectl get nodes  # Verify cluster access
```

For troubleshooting, architecture details, and advanced configuration, refer to [terraform/README.md](terraform/README.md).

---

## 2. Build and Push the Application Docker Image

The app Dockerfile lives in `application_code/Dockerfile` and builds a non-root, production-ready Node.js image.

### 2.1 Retrieve the ECR repository URL

From the Terraform outputs or AWS console, find the **ECR repository URI**, e.g.:

```text
050752606469.dkr.ecr.ap-south-1.amazonaws.com/swimlane-app
```

Pick a tag (e.g. `0.3`):

```sh
export AWS_ACCOUNT_ID=050752606469
export AWS_REGION=ap-south-1
export ECR_REPO=swimlane-app
export IMAGE_TAG=0.3
export IMAGE_URI=$AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com/$ECR_REPO:$IMAGE_TAG
```

### 2.2 Build and push

From repo root:

```sh
cd application_code

# Authenticate Docker to ECR
aws ecr get-login-password --region $AWS_REGION \
  | docker login \
      --username AWS \
      --password-stdin $AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com

# Build image
docker build -t $IMAGE_URI .

# Push image
docker push $IMAGE_URI
```

### 2.3 Configure Helm chart to use this image

In `helm/swimlane-app/values.yaml`, set:

```yaml
image:
  repository: 050752606469.dkr.ecr.ap-south-1.amazonaws.com/swimlane-app
  tag: "0.3"
  pullPolicy: IfNotPresent
```

(Adjust repo, region, and tag as needed.)

---

## 3. MongoDB Deployment in Kubernetes

MongoDB runs as a **replicated StatefulSet** inside the Kubernetes cluster, reachable via the headless service referenced in the application’s connection string:

```yaml
env:
  - name: MONGODB_URL
    value: "mongodb://root:<password>@mongodb-headless.mongodb.svc.cluster.local:27017/dev?replicaSet=rs0&authSource=admin"
```

Key points:

- MongoDB is expected to be deployed in a `mongodb` namespace with:
  - Headless service: `mongodb-headless.mongodb.svc.cluster.local`
  - Replica set: `rs0`
  - Auth enabled with `root` user and password
- You can deploy this using any MongoDB Helm chart or manifest that exposes the above endpoint. For example, with a popular chart:

```sh
kubectl create namespace mongodb

# Example only – adjust chart name/values to your chosen MongoDB chart
helm upgrade --install mongodb <your-mongodb-chart> \
  --namespace mongodb \
  --set architecture=replicaset \
  --set auth.rootUser=root \
  --set auth.rootPassword=<password> \
  --set replicaSetName=rs0
```

Ensure that the values you use (username, password, replicaSet name, namespace, and service name) match the `MONGODB_URL` configured in the app Helm chart.

---

## 4. Deploying the Swimlane Application with Helm

The app Helm chart is in `helm/swimlane-app`.

**📖 For detailed Helm chart documentation, see [helm/swimlane-app/README.md](helm/swimlane-app/README.md)**

### Quick Start

1. **Update configuration** - Edit `helm/swimlane-app/values.yaml`:
   - Set `image.repository` and `image.tag` to match your ECR image
   - Update `ingress.annotations.alb.ingress.kubernetes.io/certificate-arn` with your ACM certificate ARN
   - Update `ingress.hosts[0].host` with your domain name
   - Verify `env[0].value` (MONGODB_URL) matches your MongoDB deployment

2. **Install the chart**:

```sh
cd helm/swimlane-app
kubectl create namespace swimlane-app || true
helm upgrade --install swimlane-app . --namespace swimlane-app
```

3. **Verify deployment**:

```sh
kubectl get pods -n swimlane-app
kubectl get svc -n swimlane-app
kubectl get ingress -n swimlane-app
```

For configuration options, troubleshooting, upgrade procedures, and feature details, refer to [helm/swimlane-app/README.md](helm/swimlane-app/README.md).

---

## 5. Accessing the Application and Adding a Record

The application is **live** at:

- **https://www.jayvardhan.cv/**

You can register an account, log in, and create new articles/records there to verify end-to-end functionality.

If you are deploying your own copy:

1. Once the Ingress/ALB is up, note the **ALB DNS name** from the AWS console or via `kubectl get ingress -n swimlane-app`.
2. If you use a custom domain, create a DNS **CNAME** pointing to the ALB DNS.
3. Open the app at `https://<your-domain>` (e.g. `https://swimlane.jayvardhan.cv`).

---

## Screenshots







![Running application with new record](docs/app-with-record.png)
![Running application with new record](docs/add-record.png)


---

## 6. Security, Scalability, and Resilience Notes

- **Docker image security**
  - Based on `node:18-alpine` for a small surface area.
  - Runs as a **non-root** user (`nodejs`, uid 1001).
  - Uses `npm ci` and **production-only dependencies** in the final image.

- **Cluster and infra hardening**
  - **Multi-AZ VPC** with public/private subnets (`terraform/modules/vpc`).
  - **EKS managed node group** with auto-scaling (min 1, max 3 nodes).
  - **AWS Load Balancer Controller** for managed ALB Ingress.
  - **ECR** with:
    - Immutable tags
    - Image scanning enabled (`scan_on_push = true`).

- **Application reliability & scalability**
  - Helm chart:
    - **Horizontal Pod Autoscaler** enabled (`autoscaling` block with CPU/memory thresholds).
    - **Topology spread constraints** to distribute pods across AZs.
    - **Liveness and readiness probes** hitting `/` on the app.
    - **Resource requests/limits** to support safe scheduling.
  - Ingress configured with **HTTPS**, ACM certificate, and HTTP→HTTPS redirect.

- **MongoDB**
  - Runs as a separate replicated service in Kubernetes (no single-node SPOF).
  - Application points to a replica set and authenticates via `MONGODB_URL`.

---



