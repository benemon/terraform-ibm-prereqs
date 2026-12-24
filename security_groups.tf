# Copyright IBM Corp. 2026
# SPDX-License-Identifier: MPL-2.0

#------------------------------------------------------------------------------
# Security groups for the products
#------------------------------------------------------------------------------
# One empty group for each role of each product this module prepares. The product modules add the rules.
# The groups exist before any product is planned, so a product can name another's group in its own rules.
locals {
  security_group_roles = toset(concat(
    local.vault_secrets_exist ? ["vault", "vault-lb"] : [],
    local.boundary_secrets_exist ? ["boundary-controller", "boundary-api-lb", "boundary-ingress-worker", "boundary-egress-worker"] : [],
    local.tfe_secrets_exist ? ["tfe", "tfe-lb"] : [],
  ))
}

resource "ibm_is_security_group" "product" {
  for_each = var.create_vpc || var.vpc_id != null ? local.security_group_roles : []

  name           = "${var.friendly_name_prefix}-${each.key}"
  vpc            = local.vpc_id
  resource_group = var.resource_group_id
  tags           = var.common_tags
}
