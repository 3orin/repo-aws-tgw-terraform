# Hub-and-spoke: two spoke VPCs and one inspection VPC on a Transit Gateway.
# Spoke-to-spoke traffic is forced through the inspection VPC:
#   spoke -> TGW (rt "spokes": 0.0.0.0/0 -> inspection) -> inspection VPC
#         -> TGW (rt "inspection": spoke CIDRs propagated) -> other spoke

locals {
  vpcs = {
    app = {
      cidr = "10.10.0.0/16"
      subnets = {
        workload = ["10.10.0.0/24", "10.10.1.0/24"]
        tgw      = ["10.10.255.0/28", "10.10.255.16/28"] # dedicated TGW-attachment subnets
      }
    }
    shared = {
      cidr = "10.20.0.0/16"
      subnets = {
        workload = ["10.20.0.0/24", "10.20.1.0/24"]
        tgw      = ["10.20.255.0/28", "10.20.255.16/28"]
      }
    }
    inspection = {
      cidr = "10.30.0.0/16"
      subnets = {
        firewall = ["10.30.0.0/28", "10.30.0.16/28"] # where AWS Network Firewall endpoints would go
        tgw      = ["10.30.255.0/28", "10.30.255.16/28"]
      }
    }
  }
}

module "vpc" {
  source   = "../../modules/vpc"
  for_each = local.vpcs

  name    = each.key
  cidr    = each.value.cidr
  azs     = var.azs
  subnets = each.value.subnets
}

module "tgw" {
  source = "../../modules/tgw"

  name         = "hub-dev"
  route_tables = ["spokes", "inspection", "onprem"]

  attachments = {
    app = {
      vpc_id              = module.vpc["app"].vpc_id
      subnet_ids          = module.vpc["app"].subnet_ids["tgw"]
      route_table         = "spokes"
      propagate_to        = ["inspection"]
      vpc_route_table_ids = { workload = module.vpc["app"].route_table_ids["workload"] }
      vpc_routes_to_tgw   = [var.internal_summary]
    }
    shared = {
      vpc_id              = module.vpc["shared"].vpc_id
      subnet_ids          = module.vpc["shared"].subnet_ids["tgw"]
      route_table         = "spokes"
      propagate_to        = ["inspection"]
      vpc_route_table_ids = { workload = module.vpc["shared"].route_table_ids["workload"] }
      vpc_routes_to_tgw   = [var.internal_summary]
    }
    inspection = {
      vpc_id         = module.vpc["inspection"].vpc_id
      subnet_ids     = module.vpc["inspection"].subnet_ids["tgw"]
      route_table    = "inspection"
      appliance_mode = true # symmetric flows through a stateful inspection layer
      # Without a firewall, traffic hairpins straight back to the TGW.
      # With AWS Network Firewall: the tgw tier would point at the firewall endpoint in its AZ,
      # and only the firewall tier would point back at the TGW.
      vpc_route_table_ids = {
        tgw      = module.vpc["inspection"].route_table_ids["tgw"]
        firewall = module.vpc["inspection"].route_table_ids["firewall"]
      }
      vpc_routes_to_tgw = [var.internal_summary]
    }
  }

  static_routes = [
    { route_table = "spokes", destination = "0.0.0.0/0", attachment = "inspection" },
    # On-prem (VPN, see vpn.tf) reaches all internal ranges through inspection;
    # this is also the one prefix the TGW advertises to the SRX over BGP.
    { route_table = "onprem", destination = var.internal_summary, attachment = "inspection" },
  ]
}
