# Copyright IBM Corp. 2026
# SPDX-License-Identifier: MPL-2.0

#------------------------------------------------------------------------------
# DNS Services
#------------------------------------------------------------------------------
resource "ibm_resource_instance" "dns_services" {
  count = var.create_dns_zone ? 1 : 0

  name              = "${var.friendly_name_prefix}-dns"
  service           = "dns-svcs"
  plan              = "standard-dns"
  location          = "global"
  resource_group_id = var.resource_group_id

  tags = var.common_tags
}

resource "ibm_dns_zone" "this" {
  count = var.create_dns_zone ? 1 : 0

  instance_id = ibm_resource_instance.dns_services[0].guid
  name        = var.dns_zone_name
}

resource "ibm_dns_permitted_network" "this" {
  count = var.create_dns_zone ? 1 : 0

  instance_id = ibm_resource_instance.dns_services[0].guid
  zone_id     = ibm_dns_zone.this[0].zone_id
  vpc_crn     = data.ibm_is_vpc.dns[0].crn
  type        = "vpc"
}

data "ibm_is_vpc" "dns" {
  count = var.create_dns_zone ? 1 : 0

  identifier = local.vpc_id
}
