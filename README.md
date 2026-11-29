# terraform-aws-eks-vpc

[![Terraform](https://github.com/Branson404/terraform-aws-eks-vpc/actions/workflows/terraform.yml/badge.svg)](https://github.com/Branson404/terraform-aws-eks-vpc/actions/workflows/terraform.yml)

Terraform for an AWS network (VPC, public and private subnets, optional NAT gateway) and an Amazon EKS cluster with a managed node group, split into two small modules. All sizes, CIDRs and names come from variables.

> **Read first: cost and network egress.** The nodes live in *private* subnets. By default (`enable_nat_gateway = true`) this stack creates **one NAT gateway**, which is what lets the nodes reach ECR, the EKS API and the internet. A NAT gateway is billed per hour plus per GB processed (roughly US$32 per month plus data charges in us-east-1 at the time of writing; check the current AWS price list), on top of the EKS control plane and the EC2 nodes. With `enable_nat_gateway = false` the nodes have no route out and cannot join the cluster unless you provide VPC endpoints yourself.

## Architecture

```mermaid
flowchart TB
    subgraph VPC["VPC (module vpc)"]
        IGW[Internet gateway]
        subgraph PUB["Public subnets"]
            RT[Public route table 0.0.0.0/0 to IGW]
            NAT[NAT gateway]
        end
        subgraph PRIV["Private subnets"]
            PRT[Private route table 0.0.0.0/0 to NAT]
            subgraph EKS["EKS (module eks)"]
                CP[EKS control plane]
                NG[Managed node group]
            end
        end
    end
    IAMC[IAM role: cluster] --> CP
    IAMN[IAM role: nodes] --> NG
    CP --- NG
    PUB --- IGW
    PRIV --- NAT
```

## What it creates

| Module | Resources |
| --- | --- |
| `modules/vpc` | VPC with DNS support, internet gateway, public subnets, private subnets, a public route table (to the internet gateway), and, when `enable_nat_gateway` is true, an Elastic IP, one NAT gateway in the first public subnet and a private route table (to the NAT gateway) associated with the private subnets. Subnets carry the Kubernetes cluster and load-balancer tags. |
| `modules/eks` | EKS cluster and its IAM role (`AmazonEKSClusterPolicy`), managed node group and node IAM role (`AmazonEKSWorkerNodePolicy`, `AmazonEKS_CNI_Policy`, `AmazonEC2ContainerRegistryReadOnly`). The cluster and the node group run in the private subnets. The API endpoint access (public and private) is configurable. |

## Layout

```
.
├── main.tf                  # wires the two modules together
├── variables.tf             # root inputs (no defaults)
├── outputs.tf
├── provider.tf
├── versions.tf              # Terraform >= 1.5, AWS provider ~> 6.0
├── terraform.tfvars.example # copy to terraform.tfvars
├── backend.tf.example       # optional S3 + DynamoDB remote state
└── modules/
    ├── vpc/
    └── eks/
```

## Prerequisites

- Terraform 1.5 or newer (checked with 1.17.2) and the AWS provider 6.x
- AWS credentials with permission to create VPC, IAM and EKS resources
- `kubectl` and the AWS CLI if you want to use the cluster afterwards
- Optional: an S3 bucket and a DynamoDB table (partition key `LockID`) if you want remote state

## Usage

```sh
cp terraform.tfvars.example terraform.tfvars   # edit the values
# optional remote state:
# cp backend.tf.example backend.tf             # edit the placeholders

terraform init
terraform plan
terraform apply
```

Then point `kubectl` at the cluster:

```sh
aws eks update-kubeconfig --region <aws_region> --name <cluster_name>
```

Remove everything with `terraform destroy`.

> **Cost warning:** the EKS control plane, the EC2 worker nodes and the NAT gateway are billed for as long as they exist. Destroy the stack when you are done testing.

### Several environments

The code has no environment switch of its own: different `tfvars` files alone do **not** isolate environments, because they share one state. To run, for example, `dev` and `prod` side by side, give each its own state **and** its own names:

- use a different state: one backend `key` per environment (`eks/dev/terraform.tfstate`, `eks/prod/terraform.tfstate`, see `backend.tf.example`) or one Terraform workspace per environment, and
- use a different `cluster_name` and CIDR per environment, since the IAM roles are named after the cluster and the VPCs should not overlap.

Applying another environment's `tfvars` to an existing state would try to replace the first environment.

### Subnets and availability zones

Each subnet is placed in the availability zone at the same position as its key in the *sorted* key list of its map (`private-1` gets the first zone, `private-2` the second). Two consequences: you cannot define more subnets per map than the region has zones, and renaming or inserting a key can move existing subnets to another zone, which makes Terraform replace them. Choose key names once and keep them.

### Kubernetes API endpoint access

By default the API endpoint is reachable from the internet and from inside the VPC (`cluster_endpoint_public_access = true`, `cluster_endpoint_private_access = true`). Putting the cluster and nodes in private subnets does **not** make the API private. To make it private only, set `cluster_endpoint_public_access = false`; you then need a network path into the VPC (VPN, bastion, peering or Direct Connect) to run `kubectl`. Setting both to `false` is rejected by AWS.

## Inputs

| Name | Type | Description |
| --- | --- | --- |
| `aws_region` | `string` | AWS region to deploy into |
| `cluster_name` | `string` | Name of the EKS cluster; also the prefix of the IAM roles and part of the subnet tags |
| `vpc_cidr` | `string` | CIDR block of the VPC |
| `public_subnets` | `map(string)` | Public subnets, name to CIDR; one availability zone each, in key order |
| `private_subnets` | `map(string)` | Private subnets, name to CIDR; used by the cluster and the node group |
| `instance_types` | `list(string)` | Instance types of the node group |
| `desired_size` | `number` | Desired number of nodes |
| `min_size` | `number` | Minimum number of nodes |
| `max_size` | `number` | Maximum number of nodes |
| `enable_nat_gateway` | `bool` | Create one NAT gateway for the private subnets (default `true`) |
| `cluster_endpoint_public_access` | `bool` | API endpoint reachable from the internet (default `true`) |
| `cluster_endpoint_private_access` | `bool` | API endpoint reachable from inside the VPC (default `true`) |

The first nine inputs have no default; the last three do. `terraform.tfvars.example` shows a complete set of values.

## Outputs

| Name | Description |
| --- | --- |
| `cluster_name` | Name of the EKS cluster |
| `cluster_endpoint` | API server endpoint |

## Status and known limitations

Please read this before using it for anything real.

- **Checked:** `terraform fmt -check -recursive`, `terraform init -backend=false` and `terraform validate` pass with Terraform 1.17.2, and `tflint` (v0.66.0, default rules) reports no issues. GitHub Actions runs fmt, init and validate on pushes to `main` and on pull requests; they need no AWS account.
- **Not tested:** the stack has never been planned or applied against AWS by me or by CI, and there is no automated test of a running cluster. Whether nodes join the cluster behind the NAT gateway has not been verified.
- **One NAT gateway** serves all private subnets: cheaper than one per zone, but one zone's outage can cut outbound traffic for all nodes. No VPC endpoints are created.
- **No** cluster logging, secrets encryption, add-ons, node-group tags or resource tags beyond the subnet tags are configured.
- Other branches of this repository hold earlier variants (`m32`: RDS with a VPC, `prod`: an EKS version with an S3 backend and DynamoDB lock). They are not part of `main` and are not maintained.

## License

No license file has been added yet.
