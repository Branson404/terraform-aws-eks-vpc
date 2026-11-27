# terraform-eks-multi-env

[![Terraform](https://github.com/Branson404/terraform-eks-multi-env/actions/workflows/terraform.yml/badge.svg)](https://github.com/Branson404/terraform-eks-multi-env/actions/workflows/terraform.yml)

Terraform for an AWS network and an Amazon EKS cluster with a managed node group, split into two small modules. All sizes, CIDRs and names come from variables, so the same code can be applied with different `tfvars` files for different environments.

## Architecture

```mermaid
flowchart TB
    subgraph VPC["VPC (module vpc)"]
        IGW[Internet gateway]
        subgraph PUB["Public subnets"]
            RT[Public route table 0.0.0.0/0 to IGW]
        end
        subgraph PRIV["Private subnets"]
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
```

## What it creates

| Module | Resources |
| --- | --- |
| `modules/vpc` | VPC with DNS support, internet gateway, public subnets, private subnets, a public route table associated with the public subnets. Subnets carry the Kubernetes cluster and load-balancer tags. |
| `modules/eks` | EKS cluster and its IAM role (`AmazonEKSClusterPolicy`), managed node group and node IAM role (`AmazonEKSWorkerNodePolicy`, `AmazonEKS_CNI_Policy`, `AmazonEC2ContainerRegistryReadOnly`). The cluster and the node group run in the private subnets. |

## Layout

```
.
├── main.tf                  # wires the two modules together
├── variables.tf             # root inputs (no defaults)
├── outputs.tf
├── provider.tf
├── versions.tf              # AWS provider ~> 6.0
├── terraform.tfvars.example # copy to terraform.tfvars
├── backend.tf.example       # optional S3 + DynamoDB remote state
└── modules/
    ├── vpc/
    └── eks/
```

## Prerequisites

- Terraform (a version that supports AWS provider 6.x)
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

> **Cost warning:** an EKS control plane and the EC2 worker nodes are billed for as long as they exist. Destroy the stack when you are done testing.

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

None of the inputs has a default. `terraform.tfvars.example` shows a complete set of values.

## Outputs

| Name | Description |
| --- | --- |
| `cluster_name` | Name of the EKS cluster |
| `cluster_endpoint` | API server endpoint |

## Status and known limitations

Please read this before using it for anything real.

- **Checked automatically:** GitHub Actions runs `terraform fmt -check`, `terraform init -backend=false` and `terraform validate` on every push and pull request. These need no AWS account.
- **Not tested here:** the stack has not been planned or applied by the CI, and there is no automated test of the running cluster.
- **Private subnets have no route out.** Only the public subnets get a route table (to the internet gateway). There is no NAT gateway and no VPC endpoints, so nodes in the private subnets cannot reach the internet, ECR or the EKS API through this code alone. Add a NAT gateway with a private route table, or VPC endpoints, before relying on it.
- The `vpc_id` input of the `eks` module is declared but not used.
- No resource tags, no cluster logging, no secrets encryption and no add-ons are configured.
- Other branches of this repository hold earlier variants: `m32` (RDS with a VPC) and `prod` (an EKS version with an S3 backend and DynamoDB lock). They are not part of `main`.

## License

No license file has been added yet.
