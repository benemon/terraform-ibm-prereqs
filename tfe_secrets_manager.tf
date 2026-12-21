# Copyright IBM Corp. 2026
# SPDX-License-Identifier: MPL-2.0

#------------------------------------------------------------------------------
# TFE Secrets
#------------------------------------------------------------------------------
resource "ibm_sm_secret_group" "tfe" {
  count = local.tfe_secrets_exist ? 1 : 0

  instance_id = local.secrets_manager_instance_guid
  region      = var.region
  name        = "${var.friendly_name_prefix}-tfe"
  description = "TFE secrets."

  lifecycle {
    precondition {
      condition     = var.create_secrets_manager_instance || var.secrets_manager_instance_guid != null
      error_message = "TFE secret values are set, so either `create_secrets_manager_instance` must be `true` or `secrets_manager_instance_guid` must be set."
    }
  }
}

#------------------------------------------------------------------------------
# License
#------------------------------------------------------------------------------
resource "ibm_sm_arbitrary_secret" "tfe_license" {
  count = nonsensitive(var.tfe_license_secret_value != null) ? 1 : 0

  instance_id     = local.secrets_manager_instance_guid
  region          = var.region
  secret_group_id = ibm_sm_secret_group.tfe[0].secret_group_id
  name            = "${var.friendly_name_prefix}-${var.tfe_license_secret_name}"
  description     = "Raw contents of the TFE license file stored as a string."
  payload         = var.tfe_license_secret_value
}

#------------------------------------------------------------------------------
# Encryption Password
#------------------------------------------------------------------------------
resource "ibm_sm_arbitrary_secret" "tfe_encryption_password" {
  count = nonsensitive(var.tfe_encryption_password_secret_value != null) ? 1 : 0

  instance_id     = local.secrets_manager_instance_guid
  region          = var.region
  secret_group_id = ibm_sm_secret_group.tfe[0].secret_group_id
  name            = "${var.friendly_name_prefix}-${var.tfe_encryption_password_secret_name}"
  description     = "String value of TFE encryption password."
  payload         = var.tfe_encryption_password_secret_value
}

#------------------------------------------------------------------------------
# Database Password
#------------------------------------------------------------------------------
resource "ibm_sm_arbitrary_secret" "tfe_database_password" {
  count = nonsensitive(var.tfe_database_password_secret_value != null) ? 1 : 0

  instance_id     = local.secrets_manager_instance_guid
  region          = var.region
  secret_group_id = ibm_sm_secret_group.tfe[0].secret_group_id
  name            = "${var.friendly_name_prefix}-${var.tfe_database_password_secret_name}"
  description     = "String value of TFE database password."
  payload         = var.tfe_database_password_secret_value
}

#------------------------------------------------------------------------------
# Redis Password
#------------------------------------------------------------------------------
resource "ibm_sm_arbitrary_secret" "tfe_redis_password" {
  count = nonsensitive(var.tfe_redis_password_secret_value != null) ? 1 : 0

  instance_id     = local.secrets_manager_instance_guid
  region          = var.region
  secret_group_id = ibm_sm_secret_group.tfe[0].secret_group_id
  name            = "${var.friendly_name_prefix}-${var.tfe_redis_password_secret_name}"
  description     = "String value of TFE Redis password."
  payload         = var.tfe_redis_password_secret_value
}

#------------------------------------------------------------------------------
# TLS Certificate, Private Key and CA Bundle (PEM format)
#------------------------------------------------------------------------------
resource "ibm_sm_imported_certificate" "tfe_tls" {
  count = nonsensitive(var.tfe_tls_cert_pem != null) ? 1 : 0

  instance_id     = local.secrets_manager_instance_guid
  region          = var.region
  secret_group_id = ibm_sm_secret_group.tfe[0].secret_group_id
  name            = "${var.friendly_name_prefix}-${var.tfe_tls_secret_name}"
  description     = "TFE TLS certificate, private key and CA bundle in PEM format."
  certificate     = var.tfe_tls_cert_pem
  private_key     = var.tfe_tls_privkey_pem # HashiCorpIgnore
  intermediate    = var.tfe_tls_ca_bundle_pem
}
