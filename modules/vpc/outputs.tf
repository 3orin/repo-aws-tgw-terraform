output "vpc_id" {
  description = "VPC ID."
  value       = aws_vpc.this.id
}

output "cidr" {
  description = "VPC IPv4 CIDR block."
  value       = aws_vpc.this.cidr_block
}

output "subnet_ids" {
  description = "Subnet IDs per tier, in var.azs order."
  value = {
    for tier, cidrs in var.subnets : tier => [
      for az in var.azs : aws_subnet.this["${tier}-${az}"].id
    ]
  }
}

output "route_table_ids" {
  description = "Route table ID per tier."
  value       = { for tier, rt in aws_route_table.this : tier => rt.id }
}
