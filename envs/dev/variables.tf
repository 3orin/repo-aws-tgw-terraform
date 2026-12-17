variable "region" {
  description = "AWS region."
  type        = string
  default     = "ap-southeast-2"
}

variable "azs" {
  description = "Two Availability Zones in the region."
  type        = list(string)
  default     = ["ap-southeast-2a", "ap-southeast-2b"]
}

variable "demo_hosts_enabled" {
  description = "Create the two private test hosts and the EC2 Instance Connect Endpoint."
  type        = bool
  default     = true
}

variable "demo_instance_type" {
  description = "Instance type for the test hosts (ARM, smallest available)."
  type        = string
  default     = "t4g.nano"
}

variable "vpn_enabled" {
  description = "Create the Site-to-Site VPN to the on-prem firewall."
  type        = bool
  default     = true
}

variable "onprem_public_ip" {
  description = "Public IP of the on-prem firewall (customer gateway). Supplied as a secret via TF_VAR_onprem_public_ip."
  type        = string
  default     = null
  sensitive   = true

  validation {
    condition     = var.onprem_public_ip == null || can(cidrhost("${var.onprem_public_ip}/32", 0))
    error_message = "onprem_public_ip must be an IPv4 address."
  }
}

variable "onprem_bgp_asn" {
  description = "Private BGP ASN of the on-prem firewall."
  type        = number
  default     = 65010
}

variable "onprem_nat_cidr" {
  description = "Range on-prem clients are source-NATed into before entering the tunnel; allowed to SSH to host-app."
  type        = string
  default     = "10.99.0.0/16"
}

variable "lab_ssh_public_key" {
  description = "Public half of the lab SSH key (the private key never leaves the admin PC)."
  type        = string
  default     = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJVkrf9PkJJtG3pYQbBuIHYiVHhq7Ajrsw0fBitYYVQh aws-lab"
}

variable "internal_summary" {
  description = "Summary of all internal address space; VPCs send it to the Transit Gateway."
  type        = string
  default     = "10.0.0.0/8"
}
