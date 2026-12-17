# Offline design checks: runs against a mocked AWS provider, so no credentials
# and no AWS calls. Run: terraform init -backend=false && terraform test

mock_provider "aws" {}

run "hub_and_spoke_design" {
  command = apply # "apply" against the mock: computed IDs become fake values

  variables {
    onprem_public_ip = "203.0.113.10" # documentation range (RFC 5737), not a real endpoint
  }

  assert {
    condition     = length(aws_vpn_connection.onprem) == 1 && aws_vpn_connection.onprem[0].static_routes_only == false
    error_message = "Expected one BGP (dynamic) VPN to on-prem."
  }

  assert {
    condition     = contains(keys(module.tgw.route_table_ids), "onprem")
    error_message = "The VPN needs its own TGW route table."
  }

  assert {
    condition     = length(module.vpc) == 3
    error_message = "Expected three VPCs: app, shared, inspection."
  }

  assert {
    condition     = toset(keys(module.tgw.attachment_ids)) == toset(["app", "shared", "inspection"])
    error_message = "Every VPC must be attached to the Transit Gateway."
  }

  assert {
    condition     = module.tgw.route_table_ids["spokes"] != module.tgw.route_table_ids["inspection"]
    error_message = "Spokes and inspection need separate TGW route tables."
  }

  assert {
    condition     = toset(keys(aws_instance.demo)) == toset(["app", "shared"])
    error_message = "Expected one test host in app and one in shared."
  }

  assert {
    condition     = alltrue([for h in aws_instance.demo : h.associate_public_ip_address == false && h.metadata_options[0].http_tokens == "required"])
    error_message = "Test hosts must have no public IP and IMDSv2 only."
  }

  assert {
    condition     = length(module.vpc["app"].subnet_ids["tgw"]) == 2 && length(module.vpc["inspection"].subnet_ids["firewall"]) == 2
    error_message = "TGW and firewall subnets must exist in both AZs."
  }
}
