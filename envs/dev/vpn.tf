# Site-to-Site VPN: Transit Gateway <-> on-prem firewall (Juniper SRX), BGP over two IPsec tunnels.
#
# Routing (both directions go through the inspection VPC):
#   on-prem -> VPN attachment (TGW rt "onprem": 10.0.0.0/8 -> inspection) -> inspection VPC
#           -> TGW rt "inspection" (VPC CIDRs propagated) -> spoke VPC
#   spoke   -> TGW rt "spokes" (0.0.0.0/0 -> inspection) -> inspection VPC
#           -> TGW rt "inspection" (on-prem prefix propagated from BGP) -> VPN
#
# The TGW advertises the routes of its associated table ("onprem": 10.0.0.0/8) to the SRX.
# The SRX advertises only its lab NAT range. Tunnel 1 is primary; the SRX prepends its
# AS path on tunnel 2 so AWS also prefers tunnel 1 (no asymmetric flows through a stateful firewall).
#
# The on-prem public IP is a GitHub secret (TF_VAR_onprem_public_ip) and is marked sensitive,
# so it never appears in the code, the PR plan comment or the logs.

locals {
  vpn_tunnel_options = {
    ike_versions                 = ["ikev2"]
    phase1_encryption_algorithms = ["AES256"]
    phase1_integrity_algorithms  = ["SHA2-256"]
    phase1_dh_group_numbers      = [14]
    phase2_encryption_algorithms = ["AES256"]
    phase2_integrity_algorithms  = ["SHA2-256"]
    phase2_dh_group_numbers      = [14]
  }
}

resource "aws_customer_gateway" "onprem" {
  count = var.vpn_enabled ? 1 : 0

  bgp_asn    = var.onprem_bgp_asn
  ip_address = var.onprem_public_ip
  type       = "ipsec.1"

  tags = {
    Name = "cgw-onprem-srx"
  }
}

resource "aws_vpn_connection" "onprem" {
  count = var.vpn_enabled ? 1 : 0

  customer_gateway_id = aws_customer_gateway.onprem[0].id
  transit_gateway_id  = module.tgw.transit_gateway_id
  type                = "ipsec.1"
  static_routes_only  = false # BGP

  # Fixed inside addresses, so the SRX config is predictable (AWS side = .1/.5, SRX = .2/.6).
  tunnel1_inside_cidr = "169.254.100.0/30"
  tunnel2_inside_cidr = "169.254.100.4/30"

  tunnel1_ike_versions                 = local.vpn_tunnel_options.ike_versions
  tunnel1_phase1_encryption_algorithms = local.vpn_tunnel_options.phase1_encryption_algorithms
  tunnel1_phase1_integrity_algorithms  = local.vpn_tunnel_options.phase1_integrity_algorithms
  tunnel1_phase1_dh_group_numbers      = local.vpn_tunnel_options.phase1_dh_group_numbers
  tunnel1_phase2_encryption_algorithms = local.vpn_tunnel_options.phase2_encryption_algorithms
  tunnel1_phase2_integrity_algorithms  = local.vpn_tunnel_options.phase2_integrity_algorithms
  tunnel1_phase2_dh_group_numbers      = local.vpn_tunnel_options.phase2_dh_group_numbers

  tunnel2_ike_versions                 = local.vpn_tunnel_options.ike_versions
  tunnel2_phase1_encryption_algorithms = local.vpn_tunnel_options.phase1_encryption_algorithms
  tunnel2_phase1_integrity_algorithms  = local.vpn_tunnel_options.phase1_integrity_algorithms
  tunnel2_phase1_dh_group_numbers      = local.vpn_tunnel_options.phase1_dh_group_numbers
  tunnel2_phase2_encryption_algorithms = local.vpn_tunnel_options.phase2_encryption_algorithms
  tunnel2_phase2_integrity_algorithms  = local.vpn_tunnel_options.phase2_integrity_algorithms
  tunnel2_phase2_dh_group_numbers      = local.vpn_tunnel_options.phase2_dh_group_numbers

  tags = {
    Name = "vpn-onprem-srx"
  }
}

# The VPN's TGW attachment: associated with "onprem", propagated into "inspection".
resource "aws_ec2_transit_gateway_route_table_association" "vpn" {
  count = var.vpn_enabled ? 1 : 0

  transit_gateway_attachment_id  = aws_vpn_connection.onprem[0].transit_gateway_attachment_id
  transit_gateway_route_table_id = module.tgw.route_table_ids["onprem"]
}

resource "aws_ec2_transit_gateway_route_table_propagation" "vpn_to_inspection" {
  count = var.vpn_enabled ? 1 : 0

  transit_gateway_attachment_id  = aws_vpn_connection.onprem[0].transit_gateway_attachment_id
  transit_gateway_route_table_id = module.tgw.route_table_ids["inspection"]
}
