# Offline design checks: runs against a mocked AWS provider, so no credentials
# and no AWS calls. Run: terraform init -backend=false && terraform test

mock_provider "aws" {}

run "hub_and_spoke_design" {
  command = apply # "apply" against the mock: computed IDs become fake values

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
    condition     = length(module.vpc["app"].subnet_ids["tgw"]) == 2 && length(module.vpc["inspection"].subnet_ids["firewall"]) == 2
    error_message = "TGW and firewall subnets must exist in both AZs."
  }
}
