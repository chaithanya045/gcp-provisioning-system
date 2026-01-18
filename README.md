# GCP Sandbox Provisioning System

A Terraform solution to provision isolated sandbox environments on Google Cloud Platform. Each sandbox is a completely isolated VPC with its own compute instance, BigQuery dataset, and service account.

## Prerequisites

### Required Tools

- **Terraform**: Version >= 1.0
  ```bash
  # Install Terraform (macOS)
  brew install terraform
  
  # Verify installation
  terraform version
  ```

- **Google Cloud SDK**: Latest version
  ```bash
  # Install gcloud CLI (macOS)
  brew install google-cloud-sdk
  
  # Verify installation
  gcloud version
  ```

- **GCP Project**: A GCP project with billing enabled

### Required GCP APIs

The following APIs must be enabled in your GCP project:

```bash
gcloud services enable \
  compute.googleapis.com \
  sqladmin.googleapis.com \
  bigquery.googleapis.com \
  iam.googleapis.com \
  cloudresourcemanager.googleapis.com \
  servicenetworking.googleapis.com
```

Or enable via Terraform (recommended):
```bash
terraform apply -target=google_project_service.required_apis
```

## Assumptions

1. **Single GCP Project**: All sandboxes are provisioned within a single GCP project
2. **VPC Quota**: The project has sufficient VPC quota (default: 5, can be increased via support)
3. **Billing**: The GCP project has billing enabled
4. **Permissions**: The user/service account running Terraform has the following roles:
   - `roles/compute.admin`
   - `roles/iam.serviceAccountAdmin`
   - `roles/bigquery.admin`
   - `roles/resourcemanager.projectIamAdmin`
5. **Network**: Each sandbox uses a /24 CIDR block (10.{sandbox_id}.0.0/24)
6. **Access Method**: Identity-Aware Proxy (IAP) is the default access method (external IP disabled by default)
7. **Region**: Default region is `us-central1` (configurable via variables)

## GCP Credentials Configuration

### Option 1: Application Default Credentials (Recommended)

```bash
# Authenticate with your Google account
gcloud auth application-default login

# Set your project
gcloud config set project YOUR_PROJECT_ID
```

### Option 2: Service Account Key

```bash
# Create a service account (if needed)
gcloud iam service-accounts create terraform-sa \
  --display-name="Terraform Service Account"

# Grant required roles
gcloud projects add-iam-policy-binding YOUR_PROJECT_ID \
  --member="serviceAccount:terraform-sa@YOUR_PROJECT_ID.iam.gserviceaccount.com" \
  --role="roles/compute.admin"

gcloud projects add-iam-policy-binding YOUR_PROJECT_ID \
  --member="serviceAccount:terraform-sa@YOUR_PROJECT_ID.iam.gserviceaccount.com" \
  --role="roles/iam.serviceAccountAdmin"

gcloud projects add-iam-policy-binding YOUR_PROJECT_ID \
  --member="serviceAccount:terraform-sa@YOUR_PROJECT_ID.iam.gserviceaccount.com" \
  --role="roles/bigquery.admin"

# Create and download key
gcloud iam service-accounts keys create terraform-key.json \
  --iam-account=terraform-sa@YOUR_PROJECT_ID.iam.gserviceaccount.com

# Set environment variable
export GOOGLE_APPLICATION_CREDENTIALS="$(pwd)/terraform-key.json"
```

### Option 3: Environment Variables

```bash
export GOOGLE_PROJECT="YOUR_PROJECT_ID"
export GOOGLE_REGION="us-central1"
export GOOGLE_APPLICATION_CREDENTIALS="/path/to/service-account-key.json"
```

## Usage

### 1. Initialize Terraform

```bash
cd terraform
terraform init
```

### 2. Review Configuration

Create a `terraform.tfvars` file (optional):

```hcl
project_id         = "your-gcp-project-id"
region             = "us-central1"
zone               = "us-central1-a"
sandbox_count      = 3
vm_machine_type    = "e2-micro"
enable_external_ip = false
```

### 3. Plan Changes

```bash
terraform plan -var="project_id=YOUR_PROJECT_ID" -var="sandbox_count=3"
```

### 4. Apply Configuration

```bash
# Provision 3 sandboxes
terraform apply -var="project_id=YOUR_PROJECT_ID" -var="sandbox_count=3"

# Or use tfvars file
terraform apply -var-file="terraform.tfvars"
```

### 5. View Outputs

```bash
terraform output
```

Example output:
```
sandboxes = {
  "sandbox-1" = {
    bigquery_dataset_id   = "sandbox-1_dataset"
    service_account_email = "sandbox-1-sa@project.iam.gserviceaccount.com"
    subnet_name           = "sandbox-1-subnet"
    vm_external_ip        = null
    vm_internal_ip        = "10.1.0.2"
    vm_name               = "sandbox-1-vm"
    vpc_name              = "sandbox-1-vm"
  }
  ...
}
```

### 6. Destroy Resources

```bash
terraform destroy -var="project_id=YOUR_PROJECT_ID" -var="sandbox_count=3"
```

## Client Access to Sandboxes

### Accessing VMs

#### Method 1: Identity-Aware Proxy (IAP) - Recommended

**Prerequisites:**
- IAP API enabled: `gcloud services enable iap.googleapis.com`
- User has `roles/iap.tunnelResourceAccessor` role

**SSH via IAP:**
```bash
gcloud compute ssh sandbox-1-vm \
  --zone=us-central1-a \
  --tunnel-through-iap \
  --project=YOUR_PROJECT_ID
```

#### Method 2: Direct SSH (if external IP enabled)

**Enable external IP:**
```bash
terraform apply \
  -var="project_id=YOUR_PROJECT_ID" \
  -var="sandbox_count=3" \
  -var="enable_external_ip=true"
```

**SSH directly:**
```bash
# Get external IP from outputs
EXTERNAL_IP=$(terraform output -json | jq -r '.sandboxes.value["sandbox-1"].vm_external_ip')

# SSH to VM
ssh -i ~/.ssh/gcp_key user@$EXTERNAL_IP
```

### Accessing BigQuery

#### Using Service Account

```bash
# Authenticate with service account
gcloud auth activate-service-account \
  sandbox-1-sa@YOUR_PROJECT_ID.iam.gserviceaccount.com \
  --key-file=service-account-key.json

# Query BigQuery dataset
bq query --use_legacy_sql=false \
  'SELECT * FROM `YOUR_PROJECT_ID.sandbox-1_dataset.table_name` LIMIT 10'
```

#### Using gcloud CLI

```bash
# Use your own credentials
gcloud auth application-default login

# Query dataset
bq query --use_legacy_sql=false \
  'SELECT * FROM `YOUR_PROJECT_ID.sandbox-1_dataset.table_name` LIMIT 10'
```

#### Using Python Client

```python
from google.cloud import bigquery

client = bigquery.Client(project='YOUR_PROJECT_ID')
dataset_id = 'sandbox-1_dataset'

# List tables in dataset
tables = client.list_tables(dataset_id)
for table in tables:
    print(table.table_id)
```

### Accessing from VM

VMs can access BigQuery using the attached service account:

```bash
# SSH to VM (via IAP)
gcloud compute ssh sandbox-1-vm --zone=us-central1-a --tunnel-through-iap

# Inside VM, use service account (automatically available)
gcloud auth list  # Should show service account

# Query BigQuery
bq query --use_legacy_sql=false \
  'SELECT COUNT(*) FROM `YOUR_PROJECT_ID.sandbox-1_dataset.table_name`'
```

## Configuration Variables

| Variable | Description | Default | Required |
|----------|-------------|---------|----------|
| `project_id` | GCP Project ID | - | Yes |
| `region` | GCP Region | `us-central1` | No |
| `zone` | GCP Zone | `us-central1-a` | No |
| `sandbox_count` | Number of sandboxes to provision | `1` | No |
| `vm_machine_type` | VM machine type | `e2-micro` | No |
| `vm_image` | OS image for VMs | `ubuntu-os-cloud/ubuntu-2204-lts` | No |
| `enable_external_ip` | Enable external IP for VMs | `false` | No |
| `sandbox_name_prefix` | Prefix for sandbox names | `sandbox` | No |

## Project Structure

```
terraform/
├── main.tf              # Root module - provisions N sandboxes
├── variables.tf         # Input variables
├── outputs.tf           # Output values
├── providers.tf         # Provider configuration
├── backend.tf           # Backend configuration (optional)
└── modules/
    └── sandbox/
        ├── main.tf      # Module entry point
        ├── variables.tf # Module variables
        ├── outputs.tf   # Module outputs
        ├── vpc.tf       # VPC and subnet resources
        ├── firewall.tf  # Firewall rules
        ├── compute.tf   # Compute Engine VM
        ├── bigquery.tf  # BigQuery dataset
        └── iam.tf       # Service account and IAM
```

## Troubleshooting

### Common Issues

1. **VPC Quota Exceeded**
   ```
   Error: Quota 'NETWORKS' exceeded
   ```
   Solution: Request quota increase or use multiple projects

2. **Permission Denied**
   ```
   Error: Error creating network: googleapi: Error 403: Required 'compute.networks.create' permission
   ```
   Solution: Ensure service account has `roles/compute.admin`

3. **IAP SSH Not Working**
   ```
   Error: Could not fetch resource
   ```
   Solution: Enable IAP API and grant `roles/iap.tunnelResourceAccessor`

4. **BigQuery Access Denied**
   ```
   Error: Access Denied: Dataset
   ```
   Solution: Ensure service account has BigQuery permissions

## Security Considerations

1. **External IP**: Disabled by default. Enable only if necessary.
2. **Firewall Rules**: Only allow necessary ports. SSH (22) is allowed via IAP or internet.
3. **Service Accounts**: Minimal permissions (logging, monitoring, BigQuery only).
4. **Network Isolation**: No VPC peering = complete network isolation.
5. **IAM**: Each sandbox has its own service account with scoped permissions.

## Cleanup

To destroy all resources:

```bash
terraform destroy -var="project_id=YOUR_PROJECT_ID" -var="sandbox_count=3"
```

**Note**: This will delete all sandbox resources including VPCs, VMs, BigQuery datasets, and service accounts.

## Support

For issues or questions:
1. Check the [DESIGN.md](DESIGN.md) for architecture details
2. Review [ANSWERS.md](ANSWERS.md) for scaling considerations
3. Validate Terraform code: `terraform validate`
4. Format code: `terraform fmt`
