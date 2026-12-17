# Module: tgw

A Transit Gateway with explicit route tables, VPC attachments and the VPC-side routes that point at it.

- The default route table association and propagation are **disabled**: every association, propagation and static route is declared.
- `appliance_mode` per attachment: set it on the inspection VPC so both directions of a flow stay in one AZ (needed for stateful firewalls).
- VPN ECMP support is on, ready for a Site-to-Site VPN attachment with two BGP tunnels.
- The module also adds the VPC routes towards the TGW (`vpc_route_table_ids` × `vpc_routes_to_tgw`), after the attachment exists.

## Inputs

| Name | Type | Description |
|---|---|---|
| `name` | string | Name used in tags |
| `amazon_side_asn` | number | AWS-side BGP ASN (default 64512) |
| `route_tables` | set(string) | TGW route table names |
| `attachments` | map(object) | VPC attachments (see `variables.tf`) |
| `static_routes` | list(object) | Static TGW routes |

## Outputs

`transit_gateway_id`, `route_table_ids`, `attachment_ids`.
