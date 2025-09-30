locals {
  name_prefix = "${var.env}-vpc"
  base_tags = merge({
    Environment = var.env
    ManagedBy   = "terraform"
    Project     = local.name_prefix
  }, var.tags)

  # quick check (informational only) — ensure lists lengths match
  # NOTE: Terraform's 'validation' block cannot reference other variables; so this is informational.
  list_lengths_match = length(var.azs) == length(var.public_subnet_cidrs) && length(var.azs) == length(var.private_subnet_cidrs)
}
