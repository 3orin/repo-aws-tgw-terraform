# Two tiny private test hosts to prove the routing end to end:
#   host-app (app VPC)  --TGW--> inspection VPC --TGW-->  host-shared (shared VPC, web page on :80)
# No public IPs, no internet gateway, no SSH keys. Shell access is through an
# EC2 Instance Connect Endpoint (browser shell in the AWS console, IAM-controlled).

locals {
  demo_hosts = var.demo_hosts_enabled ? {
    app = {
      subnet_id = module.vpc["app"].subnet_ids["workload"][0]
      web       = false
    }
    shared = {
      subnet_id = module.vpc["shared"].subnet_ids["workload"][0]
      web       = true
    }
  } : {}

  demo_web_user_data = <<-EOT
    #!/bin/bash
    mkdir -p /srv/www
    echo "hello from $(hostname) in the shared VPC - reached via Transit Gateway and the inspection VPC" > /srv/www/index.html
    cat > /etc/systemd/system/demo-web.service <<'UNIT'
    [Unit]
    Description=Demo web page
    After=network-online.target
    [Service]
    ExecStart=/usr/bin/python3 -m http.server 80 --directory /srv/www
    Restart=always
    [Install]
    WantedBy=multi-user.target
    UNIT
    systemctl daemon-reload
    systemctl enable --now demo-web.service
  EOT
}

data "aws_ami" "al2023_arm64" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-kernel-*-arm64"]
  }

  filter {
    name   = "architecture"
    values = ["arm64"]
  }
}

# ---------- EC2 Instance Connect Endpoint (app VPC) ----------

resource "aws_security_group" "eic" {
  count = var.demo_hosts_enabled ? 1 : 0

  name        = "eic-app"
  description = "EC2 Instance Connect Endpoint: SSH out to hosts in the app VPC only"
  vpc_id      = module.vpc["app"].vpc_id

  egress {
    description = "SSH to hosts in the app VPC"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [module.vpc["app"].cidr]
  }

  tags = {
    Name = "sg-eic-app"
  }
}

resource "aws_ec2_instance_connect_endpoint" "app" {
  count = var.demo_hosts_enabled ? 1 : 0

  subnet_id          = module.vpc["app"].subnet_ids["workload"][0]
  security_group_ids = [aws_security_group.eic[0].id]
  preserve_client_ip = false

  tags = {
    Name = "eice-app"
  }
}

# ---------- Hosts ----------

resource "aws_security_group" "demo_host" {
  for_each = local.demo_hosts

  name        = "host-${each.key}"
  description = "Demo host in the ${each.key} VPC: internal traffic only"
  vpc_id      = module.vpc[each.key].vpc_id

  ingress {
    description = "ICMP from internal address space"
    from_port   = -1
    to_port     = -1
    protocol    = "icmp"
    cidr_blocks = [var.internal_summary]
  }

  dynamic "ingress" {
    for_each = each.value.web ? [1] : []
    content {
      description = "HTTP demo page from internal address space"
      from_port   = 80
      to_port     = 80
      protocol    = "tcp"
      cidr_blocks = [var.internal_summary]
    }
  }

  dynamic "ingress" {
    for_each = each.key == "app" ? [1] : []
    content {
      description     = "SSH from the EC2 Instance Connect Endpoint only"
      from_port       = 22
      to_port         = 22
      protocol        = "tcp"
      security_groups = [aws_security_group.eic[0].id]
    }
  }

  egress {
    description = "Internal address space only (no internet path exists anyway)"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = [var.internal_summary]
  }

  tags = {
    Name = "sg-host-${each.key}"
  }
}

resource "aws_instance" "demo" {
  #checkov:skip=CKV2_AWS_41:No instance IAM role by design; access is via EC2 Instance Connect Endpoint.
  #checkov:skip=CKV_AWS_126:Detailed monitoring not needed for a short-lived lab host.
  for_each = local.demo_hosts

  ami                         = data.aws_ami.al2023_arm64.id
  instance_type               = var.demo_instance_type
  subnet_id                   = each.value.subnet_id
  vpc_security_group_ids      = [aws_security_group.demo_host[each.key].id]
  associate_public_ip_address = false
  ebs_optimized               = true

  user_data                   = each.value.web ? local.demo_web_user_data : null
  user_data_replace_on_change = true

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required" # IMDSv2 only
    http_put_response_hop_limit = 1
  }

  root_block_device {
    volume_type = "gp3"
    encrypted   = true
  }

  tags = {
    Name = "host-${each.key}"
  }
}
