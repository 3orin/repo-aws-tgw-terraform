variable "name" {
  description = "Short VPC name, used in Name tags (e.g. app)."
  type        = string
}

variable "cidr" {
  description = "VPC IPv4 CIDR block."
  type        = string
}

variable "azs" {
  description = "Availability Zones, in order. Subnet CIDR lists are matched to these by position."
  type        = list(string)
}

variable "subnets" {
  description = <<-EOT
    Subnet tiers. Key = tier name (e.g. workload, tgw, firewall); value = one CIDR per AZ,
    in the same order as var.azs. Each tier gets its own route table.
  EOT
  type        = map(list(string))

  validation {
    condition     = alltrue([for cidrs in values(var.subnets) : length(cidrs) == length(var.azs)])
    error_message = "Each subnet tier needs exactly one CIDR per AZ in var.azs."
  }
}
