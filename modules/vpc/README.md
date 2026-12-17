# Module: vpc

A private VPC (no internet gateway, no NAT) with subnet tiers spread across Availability Zones.

- One subnet per tier per AZ, one route table per tier.
- The default security group is locked down (no rules).
- Routes towards the Transit Gateway are added by the `tgw` module, so this module stays independent of it.

## Inputs

| Name | Type | Description |
|---|---|---|
| `name` | string | Short VPC name used in Name tags |
| `cidr` | string | VPC CIDR |
| `azs` | list(string) | AZs, in order |
| `subnets` | map(list(string)) | Tier name to one CIDR per AZ |

## Outputs

`vpc_id`, `cidr`, `subnet_ids` (per tier), `route_table_ids` (per tier).
