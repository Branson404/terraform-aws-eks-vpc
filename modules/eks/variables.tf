variable "cluster_name" {
  type        = string
  description = "Name of the EKS cluster."
}

variable "subnet_ids" {
  type        = list(string)
  description = "Subnets of the cluster and the node group (the private subnets)."
}

variable "instance_types" {
  type        = list(string)
  description = "Instance types of the managed node group."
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
