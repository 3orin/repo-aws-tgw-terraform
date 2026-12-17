locals {
  # One entry per subnet: "tier-az" => { tier, az, cidr }
  subnets = merge([
    for tier, cidrs in var.subnets : {
      for i, cidr in cidrs : "${tier}-${var.azs[i]}" => {
        tier = tier
        az   = var.azs[i]
        cidr = cidr
      }
    }
  ]...)
}

resource "aws_vpc" "this" {
  #checkov:skip=CKV2_AWS_11:Flow logs left out of this short-lived lab to avoid CloudWatch cost; enable in any real environment.
  cidr_block           = var.cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "vpc-${var.name}"
  }
}

# Lock down the default security group: no rules, so nothing can use it by accident.
resource "aws_default_security_group" "this" {
  vpc_id = aws_vpc.this.id

  tags = {
    Name = "sg-${var.name}-default-locked"
  }
}

resource "aws_subnet" "this" {
  for_each = local.subnets

  vpc_id                  = aws_vpc.this.id
  cidr_block              = each.value.cidr
  availability_zone       = each.value.az
  map_public_ip_on_launch = false

  tags = {
    Name = "sn-${var.name}-${each.key}"
    Tier = each.value.tier
  }
}

# One route table per tier. Routes towards the Transit Gateway are added by the tgw module.
resource "aws_route_table" "this" {
  for_each = var.subnets

  vpc_id = aws_vpc.this.id

  tags = {
    Name = "rt-${var.name}-${each.key}"
  }
}

resource "aws_route_table_association" "this" {
  for_each = local.subnets

  subnet_id      = aws_subnet.this[each.key].id
  route_table_id = aws_route_table.this[each.value.tier].id
}
