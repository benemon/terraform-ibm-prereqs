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

resource "ibm_sm_public_certificate" "vault_tls" {
  count = var.vault_tls_public_cert_common_name != null ? 1 : 0

  instance_id     = local.secrets_manager_instance_guid
  region          = var.region
  secret_group_id = ibm_sm_secret_group.vault[0].secret_group_id
  name            = "${var.friendly_name_prefix}-${var.vault_tls_secret_name}"
  description     = "Vault TLS certificate, private key and chain from a public certificate authority."
  common_name     = var.vault_tls_public_cert_common_name
  ca              = var.public_certificate_ca_configuration_name
  dns             = var.public_certificate_dns_configuration_name
  key_algorithm   = "ECDSA384"

  rotation {
    auto_rotate = true
    rotate_keys = false
  }

  lifecycle {
    precondition {
      condition     = var.create_cis_domain ? ibm_cis_domain.this[0].status == "active" : true
      error_message = "The Cloud Internet Services domain is not active. Set its name servers, in the `cis_name_servers` output, at the registrar or the parent domain, then apply again."
    }
  }

  depends_on = [
    ibm_sm_public_certificate_configuration_ca_lets_encrypt.this,
    ibm_sm_public_certificate_configuration_dns_cis.this,
  ]
}
