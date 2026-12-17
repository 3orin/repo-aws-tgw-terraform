output "transit_gateway_id" {
  description = "Transit Gateway ID."
  value       = aws_ec2_transit_gateway.this.id
}

output "route_table_ids" {
  description = "TGW route table ID per name."
  value       = { for name, rt in aws_ec2_transit_gateway_route_table.this : name => rt.id }
}

output "attachment_ids" {
  description = "TGW VPC attachment ID per attachment name."
  value       = { for name, att in aws_ec2_transit_gateway_vpc_attachment.this : name => att.id }
}
