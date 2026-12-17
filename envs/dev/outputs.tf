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

output "demo_hosts" {
  description = "Test hosts: instance ID and private IP per VPC."
  value = {
    for name, host in aws_instance.demo : name => {
      instance_id = host.id
      private_ip  = host.private_ip
    }
  }
}

output "instance_connect_endpoint_id" {
  description = "EC2 Instance Connect Endpoint used for shell access to host-app."
  value       = one(aws_ec2_instance_connect_endpoint.app[*].id)
}

output "tgw_attachment_ids" {
  description = "TGW VPC attachment ID per VPC."
  value       = module.tgw.attachment_ids
}
