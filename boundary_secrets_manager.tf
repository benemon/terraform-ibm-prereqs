# Copyright IBM Corp. 2026
# SPDX-License-Identifier: MPL-2.0

#------------------------------------------------------------------------------
# Boundary Secrets
#------------------------------------------------------------------------------
resource "ibm_sm_secret_group" "boundary" {
  count = local.boundary_secrets_exist ? 1 : 0

  instance_id = local.secrets_manager_instance_guid
  region      = var.region
  name        = "${var.friendly_name_prefix}-boundary"
  description = "Boundary secrets."

  lifecycle {
    precondition {
      condition     = var.create_secrets_manager_instance || var.secrets_manager_instance_guid != null
      error_message = "Boundary secret values are set, so either `create_secrets_manager_instance` must be `true` or `secrets_manager_instance_guid` must be set."
    }
  }
}

#------------------------------------------------------------------------------
# License
#------------------------------------------------------------------------------
resource "ibm_sm_arbitrary_secret" "boundary_license" {
  count = nonsensitive(var.boundary_license_secret_value != null) ? 1 : 0

  instance_id     = local.secrets_manager_instance_guid
  region          = var.region
  secret_group_id = ibm_sm_secret_group.boundary[0].secret_group_id
  name            = "${var.friendly_name_prefix}-${var.boundary_license_secret_name}"
  description     = "Raw contents of the Boundary license file stored as a string."
  payload         = var.boundary_license_secret_value
}

#------------------------------------------------------------------------------
# Database Password
#------------------------------------------------------------------------------
resource "ibm_sm_arbitrary_secret" "boundary_database_password" {
  count = nonsensitive(var.boundary_database_password_secret_value != null) ? 1 : 0

  instance_id     = local.secrets_manager_instance_guid
  region          = var.region
  secret_group_id = ibm_sm_secret_group.boundary[0].secret_group_id
  name            = "${var.friendly_name_prefix}-${var.boundary_database_password_secret_name}"
  description     = "String value of Boundary database password."
  payload         = var.boundary_database_password_secret_value
}

#------------------------------------------------------------------------------
# TLS Certificate, Private Key and CA Bundle (PEM format)
#------------------------------------------------------------------------------
resource "ibm_sm_imported_certificate" "boundary_tls" {
  count = nonsensitive(var.boundary_tls_cert_pem != null) ? 1 : 0

  instance_id     = local.secrets_manager_instance_guid
  region          = var.region
  secret_group_id = ibm_sm_secret_group.boundary[0].secret_group_id
  name            = "${var.friendly_name_prefix}-${var.boundary_tls_secret_name}"
  description     = "Boundary TLS certificate, private key and CA bundle in PEM format."
  certificate     = var.boundary_tls_cert_pem
  private_key     = var.boundary_tls_privkey_pem
  intermediate    = var.boundary_tls_ca_bundle_pem
}
