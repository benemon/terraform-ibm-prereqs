# Copyright IBM Corp. 2026
# SPDX-License-Identifier: MPL-2.0

#------------------------------------------------------------------------------
# Cloud Internet Services
#------------------------------------------------------------------------------
locals {
  create_cis_instance = var.create_cis_domain && var.cis_instance_crn == null
  cis_instance_crn    = local.create_cis_instance ? ibm_cis.this[0].id : var.cis_instance_crn
}

resource "ibm_cis" "this" {
  count = local.create_cis_instance ? 1 : 0

  name              = "${var.friendly_name_prefix}-cis"
  plan              = var.cis_plan
  location          = "global"
  resource_group_id = var.resource_group_id

  tags = var.common_tags
}

resource "ibm_cis_domain" "this" {
  count = var.create_cis_domain ? 1 : 0

  cis_id = local.cis_instance_crn
  domain = var.cis_domain_name
}

#------------------------------------------------------------------------------
# Public certificates
#------------------------------------------------------------------------------
resource "ibm_iam_authorization_policy" "secrets_manager_cis" {
  count = var.create_public_certificate_configuration ? 1 : 0

  source_service_name         = "secrets-manager"
  source_resource_instance_id = local.secrets_manager_instance_guid
  target_service_name         = "internet-svcs"
  target_resource_instance_id = split(":", local.cis_instance_crn)[7]
  roles                       = ["Manager"]
  description                 = "Secrets Manager writes certificate validation records in Cloud Internet Services."
}

resource "ibm_sm_public_certificate_configuration_ca_lets_encrypt" "this" {
  count = var.create_public_certificate_configuration ? 1 : 0

  instance_id              = local.secrets_manager_instance_guid
  region                   = var.region
  name                     = var.public_certificate_ca_configuration_name
  lets_encrypt_environment = var.lets_encrypt_environment
  lets_encrypt_private_key = var.lets_encrypt_private_key # HashiCorpIgnore
}

resource "ibm_sm_public_certificate_configuration_dns_cis" "this" {
  count = var.create_public_certificate_configuration ? 1 : 0

  instance_id                 = local.secrets_manager_instance_guid
  region                      = var.region
  name                        = var.public_certificate_dns_configuration_name
  cloud_internet_services_crn = local.cis_instance_crn

  depends_on = [ibm_iam_authorization_policy.secrets_manager_cis]
}
