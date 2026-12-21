# Copyright IBM Corp. 2026
# SPDX-License-Identifier: MPL-2.0

#------------------------------------------------------------------------------
# Vault Secrets
#------------------------------------------------------------------------------
resource "ibm_sm_secret_group" "vault" {
  count = local.vault_secrets_exist ? 1 : 0

  instance_id = local.secrets_manager_instance_guid
  region      = var.region
  name        = "${var.friendly_name_prefix}-vault"
  description = "Vault secrets."

  lifecycle {
    precondition {
      condition     = var.create_secrets_manager_instance || var.secrets_manager_instance_guid != null
      error_message = "Vault secret values are set, so either `create_secrets_manager_instance` must be `true` or `secrets_manager_instance_guid` must be set."
    }
  }
}

#------------------------------------------------------------------------------
# License
#------------------------------------------------------------------------------
resource "ibm_sm_arbitrary_secret" "vault_license" {
  count = nonsensitive(var.vault_license_secret_value != null) ? 1 : 0

  instance_id     = local.secrets_manager_instance_guid
  region          = var.region
  secret_group_id = ibm_sm_secret_group.vault[0].secret_group_id
  name            = "${var.friendly_name_prefix}-${var.vault_license_secret_name}"
  description     = "Raw contents of the Vault license file stored as a string."
  payload         = var.vault_license_secret_value
}

#------------------------------------------------------------------------------
# TLS Certificate, Private Key and CA Bundle (PEM format)
#------------------------------------------------------------------------------
resource "ibm_sm_imported_certificate" "vault_tls" {
  count = nonsensitive(var.vault_tls_cert_pem != null) ? 1 : 0

  instance_id     = local.secrets_manager_instance_guid
  region          = var.region
  secret_group_id = ibm_sm_secret_group.vault[0].secret_group_id
  name            = "${var.friendly_name_prefix}-${var.vault_tls_secret_name}"
  description     = "Vault TLS certificate, private key and CA bundle in PEM format."
  certificate     = var.vault_tls_cert_pem
  private_key     = var.vault_tls_privkey_pem # HashiCorpIgnore
  intermediate    = var.vault_tls_ca_bundle_pem
}
