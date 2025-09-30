provider "aws" {
  region = var.region

}

#### VPC & IGW ####
resource "aws_vpc" "vpc_main" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = merge(local.base_tags, { Name = local.name_prefix })
}

resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.vpc_main.id
  tags   = merge(local.base_tags, { Name = "${local.name_prefix}-igw" })

}

#### Subnets (public & private) using for_each keyed by AZ ####
# Build a map AZ -> index for deterministic indexing into the cidr lists
locals {
  az_index_map = { for idx, az in var.azs : az => idx }
}

resource "aws_subnet" "public" {
  for_each = local.az_index_map

  vpc_id                  = aws_vpc.vpc_main.id
  availability_zone       = each.key
  cidr_block              = var.public_subnet_cidrs[each.value]
  map_public_ip_on_launch = true

  tags = merge(local.base_tags, { Name = "${local.name_prefix}-public-${each.key}", Tier = "public" })
}

resource "aws_subnet" "private" {
  for_each = local.az_index_map

  vpc_id            = aws_vpc.vpc_main.id
  availability_zone = each.key
  cidr_block        = var.private_subnet_cidrs[each.value]

  tags = merge(local.base_tags, { Name = "${local.name_prefix}-private-${each.key}", Tier = "private" })
}

#### NAT (single NAT in first public subnet) ####
resource "aws_eip" "nat" {
  count = var.create_single_nat ? 1 : 0
  tags  = merge(local.base_tags, { Name = "${local.name_prefix}-nat-eip" })
}

resource "aws_nat_gateway" "single" {
  count         = var.create_single_nat ? 1 : 0
  allocation_id = aws_eip.nat[0].id
  subnet_id     = aws_subnet.public[var.azs[0]].id
  tags          = merge(local.base_tags, { Name = "${local.name_prefix}-nat" })
  depends_on    = [aws_internet_gateway.igw]
}

#### Route tables & associations ####
# Public route table -> IGW
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.vpc_main.id
  tags   = merge(local.base_tags, { Name = "${local.name_prefix}-rt-public" })
}

resource "aws_route" "public_internet" {
  route_table_id         = aws_route_table.public.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.igw.id
}

resource "aws_route_table_association" "public_assoc" {
  for_each       = aws_subnet.public
  subnet_id      = each.value.id
  route_table_id = aws_route_table.public.id
}

# Private route tables -> NAT
resource "aws_route_table" "private" {
  vpc_id = aws_vpc.vpc_main.id
  #for_each = aws_subnet.private

  tags = merge(local.base_tags, { Name = "${local.name_prefix}-rt-private" })

}

resource "aws_route" "private_to_nat" {
  #for_each               = aws_route_table.private
  count                  = var.create_single_nat ? 1 : 0
  route_table_id         = aws_route_table.private.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_nat_gateway.single[0].id

}

resource "aws_route_table_association" "private_assoc" {
  for_each       = aws_subnet.private
  subnet_id      = each.value.id
  route_table_id = aws_route_table.private.id
}

#### Security Groups ####
# Public SG (e.g., for bastion / public servers)
resource "aws_security_group" "public_sg" {
  name        = "${local.name_prefix}-public-sg"
  vpc_id      = aws_vpc.vpc_main.id
  description = "Public security group (SSH from allowed cidr)"

  ingress {
    description = "SSH"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.allowed_ssh_cidr]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = local.base_tags
}

# Private SG (apps) - allow SSH from public_sg (example)
resource "aws_security_group" "private_sg" {
  name        = "${local.name_prefix}-private-sg"
  vpc_id      = aws_vpc.vpc_main.id
  description = "Private SG for apps - allow from public sg"

  ingress {
    description     = "Allow SSH from public SG"
    from_port       = 22
    to_port         = 22
    protocol        = "tcp"
    security_groups = [aws_security_group.public_sg.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = local.base_tags
}

#### EC2 Example (in a public subnet) ####
resource "aws_instance" "web_server" {
  ami                    = var.ec2_ami
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.public[var.azs[1]].id
  vpc_security_group_ids = [aws_security_group.public_sg.id]
  key_name               = var.key_name

  ebs_block_device {
    device_name           = "/dev/sda1"
    volume_size           = 8
    volume_type           = "gp3"
    delete_on_termination = true
  }

  tags = merge(local.base_tags, { Name = "${var.env}-web-server" })
}