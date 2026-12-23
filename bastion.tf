# Copyright IBM Corp. 2026
# SPDX-License-Identifier: MPL-2.0

#------------------------------------------------------------------------------
# Bastion
#------------------------------------------------------------------------------
locals {
  bastion_vpc_id    = var.create_vpc ? one(ibm_is_vpc.main[*].id) : var.vpc_id
  bastion_subnet_id = var.bastion_subnet_id != null ? var.bastion_subnet_id : try(ibm_is_subnet.main[0].id, null)
}

data "ibm_is_subnet" "bastion" {
  count = var.create_bastion ? 1 : 0

  identifier = local.bastion_subnet_id

  lifecycle {
    precondition {
      condition     = local.bastion_subnet_id != null
      error_message = "The bastion needs a subnet: set `subnet_cidrs` or `bastion_subnet_id`."
    }
  }
}

resource "ibm_is_instance" "bastion" {
  count = var.create_bastion ? 1 : 0

  name           = "${var.friendly_name_prefix}-bastion"
  image          = var.bastion_image_id != null ? var.bastion_image_id : local.vsi_image_id
  profile        = var.bastion_profile
  vpc            = local.bastion_vpc_id
  zone           = data.ibm_is_subnet.bastion[0].zone
  keys           = var.bastion_ssh_key_ids != null ? var.bastion_ssh_key_ids : ibm_is_ssh_key.this[*].id
  resource_group = var.resource_group_id

  primary_network_interface {
    subnet          = local.bastion_subnet_id
    security_groups = [ibm_is_security_group.bastion[0].id]
  }

  boot_volume {
    encryption = local.kms_key_crn
  }

  # Password logins are refused whatever the image's own setting. The first value sshd reads wins, so the
  # file sorts before the image's and cloud-init's drop-ins.
  user_data = <<-EOF
    #!/bin/bash
    set -euo pipefail
    cat > /etc/ssh/sshd_config.d/00-key-only.conf <<CONF
    PasswordAuthentication no
    KbdInteractiveAuthentication no
    PermitRootLogin prohibit-password
    CONF
    chmod 0600 /etc/ssh/sshd_config.d/00-key-only.conf
    sshd -t
    systemctl reload-or-restart ssh 2>/dev/null || systemctl reload-or-restart sshd
  EOF

  tags = var.common_tags

  lifecycle {
    precondition {
      condition     = data.ibm_is_subnet.bastion[0].vpc == local.bastion_vpc_id
      error_message = "The bastion subnet is not in the bastion VPC."
    }
  }

  depends_on = [ibm_iam_authorization_policy.block_storage_kms]
}

resource "ibm_is_floating_ip" "bastion" {
  count = var.create_bastion ? 1 : 0

  name           = "${var.friendly_name_prefix}-bastion"
  target         = ibm_is_instance.bastion[0].primary_network_interface[0].id
  resource_group = var.resource_group_id

  tags = var.common_tags
}

#------------------------------------------------------------------------------
# Bastion Security Group
#------------------------------------------------------------------------------
resource "ibm_is_security_group" "bastion" {
  count = var.create_bastion ? 1 : 0

  name           = "${var.friendly_name_prefix}-sg-bastion-allow"
  vpc            = local.bastion_vpc_id
  resource_group = var.resource_group_id

  tags = var.common_tags
}

resource "ibm_is_security_group_rule" "bastion_allow_ingress_ssh" {
  count = var.create_bastion ? length(var.bastion_cidr_allow_ingress_ssh) : 0

  group     = ibm_is_security_group.bastion[0].id
  direction = "inbound"
  protocol  = "tcp"
  port_min  = 22
  port_max  = 22
  remote    = var.bastion_cidr_allow_ingress_ssh[count.index]
}

resource "ibm_is_security_group_rule" "bastion_allow_egress_all" {
  count = var.create_bastion ? 1 : 0

  group     = ibm_is_security_group.bastion[0].id
  direction = "outbound"
  remote    = "0.0.0.0/0"
}
