variable "cluster_name" {
  type        = string
  description = "Name of the EKS cluster; used in the subnet tags."
}

variable "vpc_cidr" {
  type        = string
  description = "CIDR block of the VPC."
}

variable "public_subnets" {
  type        = map(string)
  description = "Public subnets, name to CIDR."
}

variable "private_subnets" {
  type        = map(string)
  description = "Private subnets, name to CIDR."
}

variable "enable_nat_gateway" {
  type        = bool
  description = "Create one NAT gateway (in the first public subnet by key order) and route the private subnets through it."
  default     = true
}
