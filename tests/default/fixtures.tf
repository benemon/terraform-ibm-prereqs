# Copyright IBM Corp. 2026
# SPDX-License-Identifier: MPL-2.0

#------------------------------------------------------------------------------
# Private Instance
#------------------------------------------------------------------------------
# An instance with no floating IP, reachable only through the bastion.
resource "ibm_is_security_group" "private" {
  name           = "ci-${local.suffix}-sg-private"
  vpc            = module.prereqs.vpc_id
  resource_group = var.resource_group_id
}

resource "ibm_is_security_group_rule" "private_allow_ingress_ssh_from_bastion" {
  group     = ibm_is_security_group.private.id
  direction = "inbound"
  protocol  = "tcp"
  port_min  = 22
  port_max  = 22
  remote    = module.prereqs.bastion_security_group_id
}

resource "ibm_is_security_group_rule" "private_allow_egress_all" {
  group     = ibm_is_security_group.private.id
  direction = "outbound"
  remote    = "0.0.0.0/0"
}

resource "ibm_is_instance" "private" {
  name           = "ci-${local.suffix}-private"
  image          = module.prereqs.vsi_image_id
  profile        = "bx2-2x8"
  vpc            = module.prereqs.vpc_id
  zone           = module.prereqs.subnet_zones[1]
  keys           = [module.prereqs.ssh_key_id]
  resource_group = var.resource_group_id

  primary_network_interface {
    subnet          = module.prereqs.subnet_ids[1]
    security_groups = [ibm_is_security_group.private.id]
  }
}
