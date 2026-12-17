variable "name" {
  description = "Transit Gateway name, used in Name tags."
  type        = string
}

variable "amazon_side_asn" {
  description = "Private BGP ASN for the AWS side of the Transit Gateway."
  type        = number
  default     = 64512
}

variable "route_tables" {
  description = "Names of the TGW route tables to create (e.g. spokes, inspection)."
  type        = set(string)
}

variable "attachments" {
  description = <<-EOT
    VPC attachments, keyed by name.
      vpc_id              - VPC to attach
      subnet_ids          - dedicated TGW-attachment subnets, one per AZ
      route_table         - TGW route table this attachment is associated with
      propagate_to        - TGW route tables this attachment's VPC CIDR is propagated into
      appliance_mode      - keep both directions of a flow in the same AZ (for stateful inspection)
      vpc_route_table_ids - VPC route tables (by tier) that get routes towards the TGW
      vpc_routes_to_tgw   - destination CIDRs to send to the TGW from those route tables
  EOT
  type = map(object({
    vpc_id              = string
    subnet_ids          = list(string)
    route_table         = string
    propagate_to        = optional(list(string), [])
    appliance_mode      = optional(bool, false)
    vpc_route_table_ids = optional(map(string), {})
    vpc_routes_to_tgw   = optional(list(string), [])
  }))
}

variable "static_routes" {
  description = "Static TGW routes: in route_table, send destination to the named attachment."
  type = list(object({
    route_table = string
    destination = string
    attachment  = string
  }))
  default = []
}
