# GCP Sandbox Provisioning System - Design Document

## High-Level Architecture

### Per-Sandbox Components

Each sandbox environment consists of the following isolated components:

1. **VPC Network**: A dedicated VPC (`sandbox-{N}-vpc`) that serves as the isolation boundary
2. **Private Subnet**: A single private subnet (`sandbox-{N}-subnet`) with CIDR range `10.{N}.0.0/24` where N is the sandbox ID
3. **Compute Engine VM**: A single VM instance (`sandbox-{N}-vm`) deployed in the private subnet
4. **BigQuery Dataset**: A dedicated dataset (`sandbox-{N}_dataset`) for analytics workloads
5. **Service Account**: A scoped service account (`sandbox-{N}-sa`) with minimal permissions

### Scaling Architecture

The system uses Terraform's `for_each` to provision N sandboxes in parallel:

- **Linear Scaling**: Each additional sandbox adds:
  - 1 VPC network
  - 1 subnet (consuming one /24 CIDR block)
  - 1 VM instance
  - 1 BigQuery dataset
  - 1 Service account
  - 4-5 Firewall rules

- **Resource Isolation**: Each sandbox is completely independent:
  - No VPC peering configured
  - No shared VPC usage
  - Separate service accounts with scoped permissions
  - Independent CIDR ranges (no overlap)

- **Resource Limits**: 
  - VPC quota: Default 5 per project (can be increased)
  - Subnet quota: Default 100 per region
  - Firewall rules: Default 250 per VPC

## Isolation Strategy

### VPC-Level Isolation

Each sandbox operates in its own VPC, providing network-level isolation:

- **No VPC Peering**: Explicitly no peering connections between sandbox VPCs
- **No Shared VPC**: Each sandbox uses its own dedicated VPC
- **Separate CIDR Ranges**: Each subnet uses a unique /24 range (`10.{sandbox_id}.0.0/24`)

### Firewall Rules

Firewall rules enforce isolation and access control:

1. **Allow Internal Traffic** (`allow-internal`):
   - Allows all TCP, UDP, and ICMP traffic within the sandbox subnet
   - Source: Subnet CIDR range
   - Target: Resources tagged with `{sandbox-name}-internal`
   - Purpose: Enable communication between components within the same sandbox

2. **Deny Cross-VPC Traffic** (`deny-cross-vpc`):
   - Explicit deny rule with high priority (1000)
   - Denies TCP, UDP, and ICMP from any source
   - Target: Resources tagged with `{sandbox-name}-internal`
   - Purpose: Explicitly document and enforce isolation (redundant but clear)

3. **SSH Access Rules**:
   - If external IP disabled: Allow SSH from IAP range (`35.235.240.0/20`)
   - If external IP enabled: Allow SSH from internet (`0.0.0.0/0`)
   - Target: Resources tagged with `{sandbox-name}-ssh`

### Service Account Isolation

Each sandbox has its own service account with scoped permissions:

- **Minimal Permissions**: Only roles needed for sandbox operation:
  - `roles/logging.logWriter`: Write logs
  - `roles/monitoring.metricWriter`: Write metrics
  - `roles/bigquery.dataEditor`: Access BigQuery dataset
- **No Cross-Sandbox Access**: Service accounts cannot access other sandbox resources

## Client Access

### VM Access Methods

1. **Identity-Aware Proxy (IAP) - Recommended**:
   - External IP disabled by default (`enable_external_ip = false`)
   - SSH via IAP: `gcloud compute ssh sandbox-{N}-vm --zone={zone} --tunnel-through-iap`
   - Requires IAP API enabled and user has `roles/iap.tunnelResourceAccessor`
   - More secure: No public IP exposure

2. **Direct SSH (Optional)**:
   - External IP enabled (`enable_external_ip = true`)
   - Direct SSH to public IP: `ssh user@<external-ip>`
   - Less secure: VM exposed to internet

### BigQuery Access

- **Service Account**: Applications use the sandbox service account credentials
- **gcloud CLI**: Users authenticate with their own credentials and access via dataset ID
- **API Access**: Using service account JSON key or application default credentials

### Network Access Patterns

- **Internal Communication**: Allowed within sandbox VPC subnet
- **External Internet**: VMs can access internet via Cloud NAT (if configured) or external IP
- **Cross-Sandbox**: Explicitly blocked via firewall rules and VPC isolation
- **GCP Services**: VMs can access GCP APIs (BigQuery, Cloud Storage, etc.) via service account

## Architecture Diagram

```
┌─────────────────────────────────────────────────────────────┐
│                    GCP Project                              │
│                                                             │
│  ┌──────────────────┐    ┌──────────────────┐             │
│  │   Sandbox 1      │    │   Sandbox 2      │   ...       │
│  │                  │    │                  │             │
│  │  VPC: sandbox-1  │    │  VPC: sandbox-2  │             │
│  │  Subnet: 10.1.0  │    │  Subnet: 10.2.0  │             │
│  │                  │    │                  │             │
│  │  ┌────────────┐  │    │  ┌────────────┐  │             │
│  │  │    VM      │  │    │  │    VM      │  │             │
│  │  │  (SA-1)    │  │    │  │  (SA-2)    │  │             │
│  │  └────────────┘  │    │  └────────────┘  │             │
│  │                  │    │                  │             │
│  │  BigQuery DS-1   │    │  BigQuery DS-2   │             │
│  └──────────────────┘    └──────────────────┘             │
│         │                        │                         │
│         └────────────────────────┘                         │
│                    (No Peering)                            │
│                                                             │
│  External Access: IAP or Direct SSH (optional)             │
└─────────────────────────────────────────────────────────────┘
```

## Assumptions

1. All sandboxes are provisioned in a single GCP project
2. VPC quota limits are sufficient for the number of sandboxes
3. IAP is the preferred access method (external IP disabled by default)
4. Each sandbox requires both VM and BigQuery (as per requirements)
5. No shared services or cross-sandbox communication needed
