# Copyright IBM Corp. 2026
# SPDX-License-Identifier: MPL-2.0

#------------------------------------------------------------------------------
# Nomad Secrets
#------------------------------------------------------------------------------
resource "ibm_sm_secret_group" "nomad" {
  count = local.nomad_secrets_exist ? 1 : 0

  instance_id = local.secrets_manager_instance_guid
  region      = var.region
  name        = "${var.friendly_name_prefix}-nomad"
  description = "Nomad secrets."

  lifecycle {
    precondition {
      condition     = var.create_secrets_manager_instance || var.secrets_manager_instance_guid != null
      error_message = "Nomad secret values are set, so either `create_secrets_manager_instance` must be `true` or `secrets_manager_instance_guid` must be set."
    }
  }
}

#------------------------------------------------------------------------------
# License
#------------------------------------------------------------------------------
resource "ibm_sm_arbitrary_secret" "nomad_license" {
  count = nonsensitive(var.nomad_license_secret_value != null) ? 1 : 0

  instance_id     = local.secrets_manager_instance_guid
  region          = var.region
  secret_group_id = ibm_sm_secret_group.nomad[0].secret_group_id
  name            = "${var.friendly_name_prefix}-${var.nomad_license_secret_name}"
  description     = "Raw contents of the Nomad license file stored as a string."
  payload         = var.nomad_license_secret_value
}

#------------------------------------------------------------------------------
# Gossip Encryption Key
#------------------------------------------------------------------------------
resource "ibm_sm_arbitrary_secret" "nomad_gossip_encryption_key" {
  count = nonsensitive(var.nomad_gossip_encryption_key_secret_value != null) ? 1 : 0

  instance_id     = local.secrets_manager_instance_guid
  region          = var.region
  secret_group_id = ibm_sm_secret_group.nomad[0].secret_group_id
  name            = "${var.friendly_name_prefix}-${var.nomad_gossip_encryption_key_secret_name}"
  description     = "String value of Nomad gossip encryption key."
  payload         = var.nomad_gossip_encryption_key_secret_value
}

#------------------------------------------------------------------------------
# TLS Certificate, Private Key and CA Bundle (PEM format)
#------------------------------------------------------------------------------
resource "ibm_sm_imported_certificate" "nomad_tls" {
  count = var.create_nomad_tls_self_signed ? 1 : 0

  instance_id     = local.secrets_manager_instance_guid
  region          = var.region
  secret_group_id = ibm_sm_secret_group.nomad[0].secret_group_id
  name            = "${var.friendly_name_prefix}-${var.nomad_tls_secret_name}"
  description     = "Nomad TLS certificate, private key and CA bundle in PEM format."
  certificate     = tls_locally_signed_cert.server[0].cert_pem
  private_key     = tls_private_key.server[0].private_key_pem
  intermediate    = tls_self_signed_cert.nomad_ca[0].cert_pem
}
