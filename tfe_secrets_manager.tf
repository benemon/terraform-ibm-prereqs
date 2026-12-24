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

}

locals {
  tfe_database_passwords_generated = local.tfe_secrets_exist ? setsubtract(
    ["admin", "user"],
    concat(
      nonsensitive(var.tfe_database_password_secret_value != null) ? ["admin"] : [],
      nonsensitive(var.tfe_database_user_password_secret_value != null) ? ["user"] : [],
    )
  ) : []
}

resource "random_password" "tfe_database" {
  for_each = local.tfe_database_passwords_generated

  length      = 32
  special     = false
  min_upper   = 2
  min_lower   = 2
  min_numeric = 2
}

resource "random_password" "tfe_encryption" {
  count = local.tfe_secrets_exist && var.tfe_encryption_password_secret_value == null ? 1 : 0

  length      = 32
  special     = false
  min_upper   = 2
  min_lower   = 2
  min_numeric = 2
}

resource "random_password" "tfe_redis" {
  count = local.tfe_secrets_exist && var.tfe_redis_password_secret_value == null ? 1 : 0

  length      = 32
  special     = false
  min_upper   = 2
  min_lower   = 2
  min_numeric = 2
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
  count = local.tfe_secrets_exist ? 1 : 0

  instance_id     = local.secrets_manager_instance_guid
  region          = var.region
  secret_group_id = ibm_sm_secret_group.tfe[0].secret_group_id
  name            = "${var.friendly_name_prefix}-${var.tfe_encryption_password_secret_name}"
  description     = "String value of TFE encryption password."
  payload         = var.tfe_encryption_password_secret_value != null ? var.tfe_encryption_password_secret_value : random_password.tfe_encryption[0].result
}

#------------------------------------------------------------------------------
# Database Password
#------------------------------------------------------------------------------
# The TFE instances read the whole of the TFE secret group. Only Terraform needs the database's admin
# password, to create the database, so it is kept where no instance can read it.
resource "ibm_sm_secret_group" "tfe_operator" {
  count = local.tfe_secrets_exist ? 1 : 0

  instance_id = local.secrets_manager_instance_guid
  region      = var.region
  name        = "${var.friendly_name_prefix}-tfe-operator"
  description = "TFE secrets that the TFE instances do not read."
}

resource "ibm_sm_arbitrary_secret" "tfe_database_password" {
  count = local.tfe_secrets_exist ? 1 : 0

  instance_id     = local.secrets_manager_instance_guid
  region          = var.region
  secret_group_id = ibm_sm_secret_group.tfe_operator[0].secret_group_id
  name            = "${var.friendly_name_prefix}-${var.tfe_database_password_secret_name}"
  description     = "String value of TFE database password."
  payload         = contains(local.tfe_database_passwords_generated, "admin") ? random_password.tfe_database["admin"].result : var.tfe_database_password_secret_value
}

resource "ibm_sm_arbitrary_secret" "tfe_database_user_password" {
  count = local.tfe_secrets_exist ? 1 : 0

  instance_id     = local.secrets_manager_instance_guid
  region          = var.region
  secret_group_id = ibm_sm_secret_group.tfe[0].secret_group_id
  name            = "${var.friendly_name_prefix}-${var.tfe_database_user_password_secret_name}"
  description     = "String value of TFE database user password."
  payload         = contains(local.tfe_database_passwords_generated, "user") ? random_password.tfe_database["user"].result : var.tfe_database_user_password_secret_value
}

#------------------------------------------------------------------------------
# Redis Password
#------------------------------------------------------------------------------
resource "ibm_sm_arbitrary_secret" "tfe_redis_password" {
  count = local.tfe_secrets_exist ? 1 : 0

  instance_id     = local.secrets_manager_instance_guid
  region          = var.region
  secret_group_id = ibm_sm_secret_group.tfe[0].secret_group_id
  name            = "${var.friendly_name_prefix}-${var.tfe_redis_password_secret_name}"
  description     = "String value of TFE Redis password."
  payload         = var.tfe_redis_password_secret_value != null ? var.tfe_redis_password_secret_value : random_password.tfe_redis[0].result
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

resource "ibm_sm_public_certificate" "tfe_tls" {
  count = var.tfe_tls_public_cert_common_name != null ? 1 : 0

  instance_id     = local.secrets_manager_instance_guid
  region          = var.region
  secret_group_id = ibm_sm_secret_group.tfe[0].secret_group_id
  name            = "${var.friendly_name_prefix}-${var.tfe_tls_secret_name}"
  description     = "TFE TLS certificate, private key and chain from a public certificate authority."
  common_name     = var.tfe_tls_public_cert_common_name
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
