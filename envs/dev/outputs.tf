output "vpc_ids" {
  description = "VPC ID per VPC name."
  value       = { for name, vpc in module.vpc : name => vpc.vpc_id }
}

output "transit_gateway_id" {
  description = "Transit Gateway ID."
  value       = module.tgw.transit_gateway_id
}

output "tgw_route_table_ids" {
  description = "TGW route table ID per name."
  value       = module.tgw.route_table_ids
}

output "tgw_attachment_ids" {
  description = "TGW VPC attachment ID per VPC."
  value       = module.tgw.attachment_ids
}
