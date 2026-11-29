variable "aws_region" {
  type        = string
  description = "AWS region to deploy into."
}

variable "cluster_name" {
  type        = string
  description = "Name of the EKS cluster. Also used as a prefix for the IAM roles and in the subnet tags."
}

variable "vpc_cidr" {
  type        = string
  description = "CIDR block of the VPC."
}

variable "public_subnets" {
  type        = map(string)
  description = "Public subnets as a map of name to CIDR block. Each subnet is placed in its own availability zone, in key order."
}

variable "private_subnets" {
  type        = map(string)
  description = "Private subnets as a map of name to CIDR block. The EKS cluster and the node group use these."
}

variable "instance_types" {
  type        = list(string)
  description = "EC2 instance types of the managed node group."
}

variable "desired_size" {
  type        = number
  description = "Desired number of worker nodes."
}

variable "min_size" {
  type        = number
  description = "Minimum number of worker nodes."
}

variable "max_size" {
  type        = number
  description = "Maximum number of worker nodes."
}

variable "enable_nat_gateway" {
  type        = bool
  description = "Create one NAT gateway so the nodes in the private subnets can reach the internet, ECR and the EKS API. Costs money while it exists."
  default     = true
}

variable "cluster_endpoint_public_access" {
  type        = bool
  description = "Whether the Kubernetes API endpoint is reachable from the internet."
  default     = true
}

variable "cluster_endpoint_private_access" {
  type        = bool
  description = "Whether the Kubernetes API endpoint is reachable from inside the VPC."
  default     = true
}
