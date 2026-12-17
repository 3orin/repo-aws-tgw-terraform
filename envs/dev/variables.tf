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

variable "internal_summary" {
  description = "Summary of all internal address space; VPCs send it to the Transit Gateway."
  type        = string
  default     = "10.0.0.0/8"
}
