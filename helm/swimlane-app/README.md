# Swimlane App Helm Chart

This Helm chart deploys the Swimlane DevOps practical application to Kubernetes.

## Overview

The chart creates:
- **Deployment** - Application pods with configurable replicas; all Secret keys mounted via envFrom
- **Secret** - Optional; stores all `secret.data` keys when `secret.create` is true
- **Service** - ClusterIP service exposing the application
- **Ingress** - ALB Ingress for external access (optional)
- **HorizontalPodAutoscaler** - Auto-scaling based on CPU/memory (optional)
- **ServiceAccount** - Kubernetes service account (optional)

## Prerequisites

- Kubernetes cluster (EKS recommended)
- `kubectl` configured to access your cluster
- `helm` v3 installed
- AWS Load Balancer Controller installed (if using ALB ingress)
- MongoDB deployed and accessible in the cluster

## Installation

### Quick Start

```sh
# Create namespace
kubectl create namespace swimlane-app

# Install chart
helm upgrade --install swimlane-app . \
  --namespace swimlane-app
```

### Custom Configuration

Install with custom values:

```sh
helm upgrade --install swimlane-app . \
  --namespace swimlane-app \
  --set image.repository=your-registry/swimlane-app \
  --set image.tag=latest \
  --set replicaCount=3
```

Or use a custom values file:

```sh
helm upgrade --install swimlane-app . \
  --namespace swimlane-app \
  --values my-values.yaml
```

## Configuration

The following table lists the configurable parameters and their default values:

| Parameter | Description | Default |
|-----------|-------------|---------|
| `replicaCount` | Number of replicas | `2` |
| `image.repository` | Container image repository | `050752606469.dkr.ecr.ap-south-1.amazonaws.com/swimlane-app` |
| `image.tag` | Container image tag | `0.3` |
| `image.pullPolicy` | Image pull policy | `IfNotPresent` |
| `service.type` | Service type | `ClusterIP` |
| `service.port` | Service port | `3000` |
| `ingress.enabled` | Enable ingress | `true` |
| `ingress.className` | Ingress class name | `alb` |
| `ingress.hosts[0].host` | Ingress hostname | `swimlane.jayvardhan.cv` |
| `secret.create` | Create a Secret from `secret.data` | `true` |
| `secret.data` | Map of key/value pairs (all keys mounted via envFrom) | `{ MONGODB_URL: "..." }` |
| `existingSecret.name` | Use existing Secret (all its keys mounted via envFrom) | `""` |
| `env` | Extra env vars | `[]` |
| `resources.requests.cpu` | CPU request | `100m` |
| `resources.requests.memory` | Memory request | `128Mi` |
| `resources.limits.cpu` | CPU limit | `300m` |
| `resources.limits.memory` | Memory limit | `512Mi` |
| `autoscaling.enabled` | Enable HPA | `true` |
| `autoscaling.minReplicas` | Minimum replicas | `1` |
| `autoscaling.maxReplicas` | Maximum replicas | `3` |
| `autoscaling.targetCPUUtilizationPercentage` | CPU target for scaling | `90` |
| `autoscaling.targetMemoryUtilizationPercentage` | Memory target for scaling | `90` |

### Secret (envFrom – all keys mounted)

All secret data is mounted into the pod via **envFrom** `secretRef`; you do not specify individual keys. Two options:

**Option 1 – Chart creates the Secret (default)**  
Define keys under `secret.data`; the chart creates a Secret and the deployment mounts it in full:

```yaml
secret:
  create: true
  data:
    MONGODB_URL: "mongodb://root:password@mongodb-headless.mongodb.svc.cluster.local:27017/dev?replicaSet=rs0&authSource=admin"
    # add more keys as needed; all are mounted as env vars

existingSecret:
  name: ""
```

**Option 2 – Use an existing Secret**  
Reference an existing Secret; all its keys are mounted:

```yaml
secret:
  create: false

existingSecret:
  name: "my-app-secret"
```

Ensure:
- MongoDB is deployed in the `mongodb` namespace
- Headless service name matches: `mongodb-headless.mongodb.svc.cluster.local`
- Replica set name and credentials are correct

### Ingress Configuration

For ALB Ingress, configure in `values.yaml`:

```yaml
ingress:
  enabled: true
  className: "alb"
  annotations:
    kubernetes.io/ingress.class: alb
    alb.ingress.kubernetes.io/scheme: internet-facing
    alb.ingress.kubernetes.io/target-type: ip
    alb.ingress.kubernetes.io/certificate-arn: arn:aws:acm:region:account:certificate/id
    alb.ingress.kubernetes.io/listen-ports: '[{"HTTP":80},{"HTTPS":443}]'
    alb.ingress.kubernetes.io/ssl-redirect: "443"
  hosts:
    - host: your-domain.com
      paths:
        - path: /
          pathType: Prefix
```

**Important:** Update the `certificate-arn` and `host` values for your environment.

## Features

### High Availability

- **Topology Spread Constraints**: Pods are spread across availability zones
- **Multiple Replicas**: Default 2 replicas (configurable)
- **Pod Disruption Budget**: Ensures minimum availability during updates

### Auto-Scaling

- **Horizontal Pod Autoscaler**: Automatically scales pods based on CPU and memory usage
- **Configurable Thresholds**: CPU and memory targets can be adjusted
- **Min/Max Replicas**: Prevents over/under-scaling

### Health Checks

- **Liveness Probe**: HTTP GET on `/` - restarts unhealthy pods
- **Readiness Probe**: HTTP GET on `/` - removes pods from service during startup

### Security

- **Non-Root User**: Container runs as non-root user (configured in Dockerfile)
- **Resource Limits**: CPU and memory limits prevent resource exhaustion
- **Service Account**: Optional service account for RBAC

### Resource Management

- **Resource Requests**: Ensures pods get minimum resources
- **Resource Limits**: Prevents pods from consuming excessive resources
- **Configurable**: All resource settings can be customized

## Upgrading

### Upgrade Chart

```sh
helm upgrade swimlane-app . \
  --namespace swimlane-app
```

### Upgrade with New Image

```sh
helm upgrade swimlane-app . \
  --namespace swimlane-app \
  --set image.tag=new-tag
```

### Rollback

```sh
helm rollback swimlane-app \
  --namespace swimlane-app
```

Or to a specific revision:

```sh
helm rollback swimlane-app 2 \
  --namespace swimlane-app
```

## Uninstallation

```sh
helm uninstall swimlane-app \
  --namespace swimlane-app
```

**Note:** This removes all resources created by the chart. Persistent data in MongoDB is not affected.

## Troubleshooting

### Pods Not Starting

```sh
# Check pod status
kubectl get pods -n swimlane-app

# Check pod logs
kubectl logs -n swimlane-app <pod-name>

# Describe pod for events
kubectl describe pod -n swimlane-app <pod-name>
```

### MongoDB Connection Issues

```sh
# Verify MongoDB service exists
kubectl get svc -n mongodb

# Test MongoDB connection from a pod
kubectl run -it --rm debug --image=mongo:latest --restart=Never -- mongo "mongodb://root:password@mongodb-headless.mongodb.svc.cluster.local:27017/dev?replicaSet=rs0&authSource=admin"
```

### Ingress Not Working

```sh
# Check ingress status
kubectl get ingress -n swimlane-app

# Describe ingress for ALB details
kubectl describe ingress -n swimlane-app swimlane-app

# Check ALB controller logs
kubectl logs -n kube-system -l app.kubernetes.io/name=aws-load-balancer-controller
```

### Auto-Scaling Not Working

```sh
# Check HPA status
kubectl get hpa -n swimlane-app

# Describe HPA for scaling events
kubectl describe hpa -n swimlane-app swimlane-app

# Check metrics server
kubectl top pods -n swimlane-app
```

## Values File Reference

See `values.yaml` for all available configuration options with detailed comments.

## Chart Structure

```
swimlane-app/
├── Chart.yaml          # Chart metadata
├── values.yaml         # Default configuration values
├── templates/          # Kubernetes manifest templates
│   ├── deployment.yaml
│   ├── secret.yaml     # Secret for MONGODB_URL (optional)
│   ├── service.yaml
│   ├── ingress.yaml
│   ├── hpa.yaml
│   ├── serviceaccount.yaml
│   └── _helpers.tpl    # Template helpers
└── README.md           # This file
```

## Support

For issues or questions:
1. Check the troubleshooting section above
2. Review Kubernetes pod logs and events
3. Verify all prerequisites are met
4. Ensure values.yaml is correctly configured
