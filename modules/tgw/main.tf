locals {
  propagations = merge([
    for att_name, att in var.attachments : {
      for rt in att.propagate_to : "${att_name}|${rt}" => {
        attachment  = att_name
        route_table = rt
      }
    }
  ]...)

  vpc_routes = merge([
    for att_name, att in var.attachments : merge([
      for tier, rt_id in att.vpc_route_table_ids : {
        for cidr in att.vpc_routes_to_tgw : "${att_name}|${tier}|${cidr}" => {
          route_table_id = rt_id
          destination    = cidr
        }
      }
    ]...)
  ]...)

  static_routes = { for r in var.static_routes : "${r.route_table}|${r.destination}" => r }
}

resource "aws_ec2_transit_gateway" "this" {
  description     = "${var.name} hub"
  amazon_side_asn = var.amazon_side_asn

  # Every association and propagation is explicit: no default route table.
  default_route_table_association = "disable"
  default_route_table_propagation = "disable"
  auto_accept_shared_attachments  = "disable"

  dns_support      = "enable"
  vpn_ecmp_support = "enable" # ready for VPN attachments with two BGP tunnels

  tags = {
    Name = "tgw-${var.name}"
  }
}

resource "aws_ec2_transit_gateway_route_table" "this" {
  for_each = var.route_tables

  transit_gateway_id = aws_ec2_transit_gateway.this.id

  tags = {
    Name = "tgw-rt-${each.key}"
  }
}

resource "aws_ec2_transit_gateway_vpc_attachment" "this" {
  for_each = var.attachments

  transit_gateway_id     = aws_ec2_transit_gateway.this.id
  vpc_id                 = each.value.vpc_id
  subnet_ids             = each.value.subnet_ids
  appliance_mode_support = each.value.appliance_mode ? "enable" : "disable"
  dns_support            = "enable"

  transit_gateway_default_route_table_association = false
  transit_gateway_default_route_table_propagation = false

  tags = {
    Name = "tgw-att-${each.key}"
  }
}

resource "aws_ec2_transit_gateway_route_table_association" "this" {
  for_each = var.attachments

  transit_gateway_attachment_id  = aws_ec2_transit_gateway_vpc_attachment.this[each.key].id
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.this[each.value.route_table].id
}

resource "aws_ec2_transit_gateway_route_table_propagation" "this" {
  for_each = local.propagations

  transit_gateway_attachment_id  = aws_ec2_transit_gateway_vpc_attachment.this[each.value.attachment].id
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.this[each.value.route_table].id
}

resource "aws_ec2_transit_gateway_route" "this" {
  for_each = local.static_routes

  destination_cidr_block         = each.value.destination
  transit_gateway_attachment_id  = aws_ec2_transit_gateway_vpc_attachment.this[each.value.attachment].id
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.this[each.value.route_table].id
}

# Routes in the VPCs pointing at the TGW. They need the attachment to exist first.
resource "aws_route" "to_tgw" {
  for_each = local.vpc_routes

  route_table_id         = each.value.route_table_id
  destination_cidr_block = each.value.destination
  transit_gateway_id     = aws_ec2_transit_gateway.this.id

  depends_on = [aws_ec2_transit_gateway_vpc_attachment.this]
}
