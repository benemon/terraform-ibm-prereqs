# Copyright IBM Corp. 2026
# SPDX-License-Identifier: MPL-2.0

locals {
  vpc_id = var.create_vpc ? one(ibm_is_vpc.main[*].id) : var.vpc_id

  # Subnets are created in the VPC this module creates, or in the given one.
  create_subnets = var.create_vpc || var.vpc_id != null
  subnet_zones   = min(length(var.subnet_cidrs), length(local.zones))

  # A VPC has one public gateway a zone. The module creates one in every zone it uses or is given one for
  # every zone it uses; it never manages part of a set.
  create_public_gateways = local.create_subnets && var.create_public_gateways && length(var.public_gateway_ids) == 0
  public_gateway_ids     = local.create_public_gateways ? ibm_is_public_gateway.main[*].id : var.public_gateway_ids
}

#------------------------------------------------------------------------------
# VPC
#------------------------------------------------------------------------------
resource "ibm_is_vpc" "main" {
  count = var.create_vpc ? 1 : 0

  name                      = "${var.friendly_name_prefix}-${var.vpc_name}"
  resource_group            = var.resource_group_id
  address_prefix_management = "manual"

  tags = var.common_tags

  lifecycle {
    precondition {
      condition     = length(var.vpc_address_prefix_cidrs) <= length(local.zones)
      error_message = "`vpc_address_prefix_cidrs` has more entries than `region` has zones."
    }
    precondition {
      condition     = length(var.vpc_address_prefix_cidrs) >= min(length(var.subnet_cidrs), length(local.zones))
      error_message = "`vpc_address_prefix_cidrs` must have an entry for every zone that `subnet_cidrs` places a subnet in."
    }
  }
}

#------------------------------------------------------------------------------
# Address Prefixes
#------------------------------------------------------------------------------
resource "ibm_is_vpc_address_prefix" "main" {
  count = var.create_vpc ? length(var.vpc_address_prefix_cidrs) : 0

  name = "${var.friendly_name_prefix}-${local.zones[count.index]}"
  vpc  = ibm_is_vpc.main[0].id
  zone = local.zones[count.index]
  cidr = var.vpc_address_prefix_cidrs[count.index]
}

#------------------------------------------------------------------------------
# Public Gateways
#------------------------------------------------------------------------------
resource "ibm_is_public_gateway" "main" {
  count = local.create_public_gateways ? local.subnet_zones : 0

  name           = "${var.friendly_name_prefix}-pgw-${local.zones[count.index]}"
  vpc            = local.vpc_id
  zone           = local.zones[count.index]
  resource_group = var.resource_group_id

  tags = var.common_tags
}

#------------------------------------------------------------------------------
# Subnets
#------------------------------------------------------------------------------
resource "ibm_is_subnet" "main" {
  count = local.create_subnets ? length(var.subnet_cidrs) : 0

  name            = "${var.friendly_name_prefix}-subnet-${count.index}-${element(local.zones, count.index)}"
  vpc             = local.vpc_id
  zone            = element(local.zones, count.index)
  ipv4_cidr_block = var.subnet_cidrs[count.index]
  public_gateway  = length(local.public_gateway_ids) > 0 ? element(local.public_gateway_ids, count.index) : null
  resource_group  = var.resource_group_id

  tags = var.common_tags

  lifecycle {
    precondition {
      condition     = length(var.public_gateway_ids) == 0 || length(var.public_gateway_ids) == local.subnet_zones
      error_message = "`public_gateway_ids` must have one entry for every zone that `subnet_cidrs` places a subnet in, in zone order."
    }
  }

  # A subnet's CIDR must sit inside an address prefix; the provider does not infer this ordering.
  depends_on = [ibm_is_vpc_address_prefix.main]
}
