# Copyright IBM Corp. 2026
# SPDX-License-Identifier: MPL-2.0

#------------------------------------------------------------------------------
# VPC SSH Key
#------------------------------------------------------------------------------
resource "ibm_is_ssh_key" "this" {
  count = var.create_ssh_key ? 1 : 0

  name           = "${var.friendly_name_prefix}-${var.ssh_key_name}"
  public_key     = var.ssh_public_key
  type           = startswith(var.ssh_public_key, "ssh-ed25519") ? "ed25519" : "rsa"
  resource_group = var.resource_group_id

  tags = var.common_tags
}
