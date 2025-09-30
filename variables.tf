# Region
variable "region" {
  description = "AWS Region"
  type        = string
  default     = "ap-south-1"
}

# Environment (dev/staging/prod)
variable "env" {
  description = "Environment name"
  type        = string
  default     = "dev"
}

# VPC
variable "vpc_cidr" {
  description = "VPC CIDR block"
  type        = string
  default     = "10.0.0.0/16"
}

# Availability Zones (explicit preferred). Keep the same length as the subnet lists.
variable "azs" {
  description = "List of AZ names to use (explicit for deterministic mapping)"
  type        = list(string)
  default     = ["ap-south-1a", "ap-south-1b", "ap-south-1c"]
}

# Public subnet cidrs — one entry per AZ above
variable "public_subnet_cidrs" {
  description = "List of public subnet CIDRs (one per AZ)"
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"]
}

# Private subnet cidrs — one entry per AZ above
variable "private_subnet_cidrs" {
  description = "List of private subnet CIDRs (one per AZ)"
  type        = list(string)
  default     = ["10.0.11.0/24", "10.0.12.0/24", "10.0.13.0/24"]
}

# NAT
variable "create_single_nat" {
  description = "Create a single NAT gateway for all private subnets (cheaper, single point of egress)"
  type        = bool
  default     = true
}

# EC2
variable "ec2_ami" {
  description = "EC2 AMI ID"
  type        = string
  default     = "ami-02d26659fd82cf299"
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t3.micro"
}

variable "key_name" {
  description = "SSH key name for EC2"
  type        = string
  default     = "rahul_aws"
}

# Security
variable "allowed_ssh_cidr" {
  description = "CIDR allowed to use SSH to public instances (avoid 0.0.0.0/0 in prod)"
  type        = string
  default     = "0.0.0.0/0"
}

# Tags (optional additional)
variable "tags" {
  description = "Additional tags"
  type        = map(string)
  default     = {}
}