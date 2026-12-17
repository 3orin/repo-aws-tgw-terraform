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

output "vpn_tunnels" {
  description = "AWS tunnel endpoints (public) and BGP neighbour addresses for the on-prem firewall config."
  value = var.vpn_enabled ? {
    tunnel1 = { aws_outside_ip = aws_vpn_connection.onprem[0].tunnel1_address, aws_inside_ip = aws_vpn_connection.onprem[0].tunnel1_vgw_inside_address, onprem_inside_ip = aws_vpn_connection.onprem[0].tunnel1_cgw_inside_address }
    tunnel2 = { aws_outside_ip = aws_vpn_connection.onprem[0].tunnel2_address, aws_inside_ip = aws_vpn_connection.onprem[0].tunnel2_vgw_inside_address, onprem_inside_ip = aws_vpn_connection.onprem[0].tunnel2_cgw_inside_address }
  } : null
}

output "vpn_tunnel_preshared_keys" {
  description = "Tunnel pre-shared keys (sensitive; read from state on the admin PC only, never printed in CI)."
  value       = var.vpn_enabled ? [aws_vpn_connection.onprem[0].tunnel1_preshared_key, aws_vpn_connection.onprem[0].tunnel2_preshared_key] : null
  sensitive   = true
}

output "tgw_attachment_ids" {
  description = "TGW VPC attachment ID per VPC."
  value       = module.tgw.attachment_ids
}
