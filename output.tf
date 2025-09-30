output "vpc_id" {
  description = "VPC ID"
  value       = aws_vpc.vpc_main.id
}

output "public_subnets" {
  description = "Public subnet IDs"
  value       = [for s in aws_subnet.public : s.id]
}

output "private_subnets" {
  description = "Private subnet IDs"
  value       = [for s in aws_subnet.private : s.id]
}

output "nat_gateway_id" {
  description = "NAT gateway id (empty if not created)"
  value       = var.create_single_nat ? aws_nat_gateway.single[0].id : ""
}

output "web_server_public_ip" {
  description = "Public IP of the sample web server"
  value       = aws_instance.web_server.public_ip
}
