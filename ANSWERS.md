# Thinking Questions - Answers

## Question 1: Scaling & Multi-Tenancy

### Problem Analysis
With 100+ sandboxes in a single GCP project, we face:
- **VPC quota limits**: Default is 5 VPCs per project (can be increased, but has limits)
- **Firewall rule complexity**: 250 rules per VPC × 100+ VPCs = 25,000+ rules to manage
- **IAM policy bloat**: 100+ service accounts with individual IAM bindings

### Recommended Changes

#### 1. **Introduce GCP Projects or Folders**

**Use GCP Projects for Isolation:**
- **When**: When you need stronger isolation boundaries, compliance requirements, or billing separation
- **Why**: 
  - Each project has its own quota limits (can scale to 100+ projects)
  - Complete resource isolation (VPCs, IAM, billing)
  - Easier to apply organization policies per tenant
  - Natural boundary for access control

**Use GCP Folders for Organization:**
- **When**: You want logical grouping while maintaining a single project
- **Why**:
  - Organize sandboxes by team, environment, or customer
  - Apply IAM policies at folder level
  - Better resource organization and management
  - Can still use multiple projects under folders

**Hybrid Approach (Recommended):**
- Use **Folders** to organize sandboxes by tenant/team
- Use **Projects** when you hit quota limits or need stronger isolation
- Example structure:
  ```
  Organization
  ├── Folder: Production-Sandboxes
  │   ├── Project: sandbox-prod-1 (10 sandboxes)
  │   ├── Project: sandbox-prod-2 (10 sandboxes)
  │   └── ...
  ├── Folder: Development-Sandboxes
  │   └── Project: sandbox-dev (50 sandboxes)
  ```

#### 2. **Shared Services Architecture**

**Central Logging Sink:**
- Create a **dedicated logging project** with a centralized logging sink
- Use **Pub/Sub** or **Cloud Storage** as the sink destination
- Each sandbox project exports logs to the central sink
- Use **IAM conditions** to ensure sandboxes can only write their own logs

**Implementation:**
```hcl
# In each sandbox project
resource "google_logging_project_sink" "central_logging" {
  name = "central-logging-sink"
  destination = "pubsub.googleapis.com/projects/central-logging/topics/logs"
  filter = "resource.type=gce_instance"
}
```

**Other Shared Services:**
- **Artifact Registry**: Central container/image registry
- **Cloud Build**: Shared CI/CD infrastructure
- **Secret Manager**: Centralized secrets with project-level access
- **Monitoring**: Centralized monitoring dashboard

#### 3. **IAM Simplification**

- **Use IAM Conditions**: Apply conditions based on resource labels/tags
- **Custom Roles**: Create sandbox-specific roles instead of individual bindings
- **Service Account Impersonation**: Use a central service account with impersonation
- **Resource Hierarchy**: Apply IAM at folder/project level instead of individual resources

#### 4. **Infrastructure as Code Improvements**

- **Terraform Workspaces**: Use workspaces for different environments
- **Modular Design**: Reusable modules with parameterized configurations
- **Policy as Code**: Use Terraform Cloud/Enterprise for policy enforcement
- **Automated Testing**: Validate configurations before deployment

---

## Question 2: Kubernetes Alternative

### Isolation Strategy within Single GKE Cluster

#### 1. **Namespace-Based Isolation**

**Primary Isolation Mechanism:**
- Each sandbox = one Kubernetes namespace
- Namespaces provide logical separation of resources
- Network policies enforce network isolation between namespaces

**Implementation:**
```yaml
# NetworkPolicy to isolate sandbox namespaces
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: sandbox-isolation
  namespace: sandbox-1
spec:
  podSelector: {}
  policyTypes:
  - Ingress
  - Egress
  ingress:
  - from:
    - namespaceSelector:
        matchLabels:
          name: sandbox-1
  egress:
  - to:
    - namespaceSelector:
        matchLabels:
          name: sandbox-1
```

#### 2. **Resource Quotas and Limits**

- **ResourceQuota**: Limit CPU, memory, storage per namespace
- **LimitRange**: Set default resource limits for pods in namespace
- **RBAC**: Namespace-scoped service accounts and roles

#### 3. **Network Policies**

- **Calico/Cilium**: Use CNI plugins that support network policies
- **Egress Policies**: Control outbound traffic from sandbox namespaces
- **Ingress Policies**: Control inbound traffic to sandbox namespaces
- **Default Deny**: Deny all traffic by default, allow only explicit rules

#### 4. **Pod Security Standards**

- **Pod Security Standards**: Apply restricted policies per namespace
- **Security Context**: Limit capabilities, run as non-root
- **Image Policies**: Restrict which container images can be used

### Supporting Google Managed Services (BigQuery)

#### 1. **Workload Identity**

**Link Kubernetes Service Accounts to GCP Service Accounts:**
```yaml
# In sandbox namespace
apiVersion: v1
kind: ServiceAccount
metadata:
  name: sandbox-sa
  namespace: sandbox-1
  annotations:
    iam.gke.io/gcp-service-account: sandbox-1-sa@project.iam.gserviceaccount.com
```

**GCP Side:**
```hcl
resource "google_service_account_iam_member" "workload_identity" {
  service_account_id = google_service_account.sandbox_sa.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "serviceAccount:${var.project_id}.svc.id.goog[sandbox-1/sandbox-sa]"
}
```

#### 2. **Service Account per Sandbox Namespace**

- Each sandbox namespace has its own GCP service account
- Service account has scoped permissions (e.g., only access specific BigQuery dataset)
- Use Workload Identity to bind K8s SA to GCP SA

#### 3. **BigQuery Access Pattern**

**From Pods in Sandbox:**
```python
from google.cloud import bigquery
from google.auth import default

# Uses Workload Identity to authenticate
credentials, project = default()
client = bigquery.Client(credentials=credentials, project=project)

# Access only the sandbox's dataset
dataset_id = f"sandbox-{namespace}_dataset"
```

#### 4. **Secret Management**

- **Secret Manager**: Store BigQuery credentials, API keys
- **Secret Store CSI Driver**: Mount secrets as volumes in pods
- **External Secrets Operator**: Sync secrets from Secret Manager to K8s secrets

### Architecture Comparison

**GKE Approach Advantages:**
- More efficient resource utilization (shared cluster)
- Faster provisioning (no VPC/subnet creation)
- Better for containerized workloads
- Native Kubernetes tooling

**GKE Approach Challenges:**
- Requires Kubernetes expertise
- Network policy complexity
- Shared cluster = shared failure domain
- More complex IAM setup (Workload Identity)

**VPC Approach Advantages:**
- Stronger isolation (network-level)
- Simpler for non-Kubernetes workloads
- Easier to understand and debug
- Better for compliance requirements

**Recommendation:**
- Use **GKE** for containerized, ephemeral sandboxes
- Use **VPC-based** for long-lived, traditional workloads
- Consider **hybrid**: GKE for dev/test, VPC for production
