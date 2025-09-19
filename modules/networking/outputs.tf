output "vpc_id" {
  description = "The ID of the VPC"
  value       = aws_vpc.main.id
}

output "vpc_cidr_block" {
  description = "The CIDR block of the VPC"
  value       = aws_vpc.main.cidr_block
}

output "private_subnet_ids" {
  description = "The IDs of the private subnets"
  value       = aws_subnet.private[*].id
}

output "public_subnet_ids" {
  description = "The IDs of the public subnets"
  value       = aws_subnet.public[*].id
}

output "nat_gateway_ids" {
  description = "The IDs of the NAT Gateways"
  value       = aws_nat_gateway.nat[*].id
}

output "vpce_bedrock_id" {
  description = "The ID of the Bedrock VPC Endpoint"
  value       = aws_vpc_endpoint.bedrock.id
}

output "vpce_bedrock_runtime_id" {
  description = "The ID of the Bedrock Runtime VPC Endpoint"
  value       = aws_vpc_endpoint.bedrock_runtime.id
}

output "vpc_endpoint_security_group_id" {
  description = "The ID of the VPC Endpoint security group"
  value       = aws_security_group.vpc_endpoints.id
}