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

}

# The Boundary controller module leaves here what a worker needs to join the controllers, and the worker module
# reads it. Both are given this group, so nothing passes from one module's outputs to the other's inputs.
resource "ibm_sm_secret_group" "boundary_worker" {
  count = local.boundary_secrets_exist ? 1 : 0

  instance_id = local.secrets_manager_instance_guid
  region      = var.region
  name        = "${var.friendly_name_prefix}-boundary-worker"
  description = "Boundary worker secrets."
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
# Database Passwords
#------------------------------------------------------------------------------
locals {
  # Databases for PostgreSQL checks a password when the database is planned, so the Boundary controller module
  # cannot generate one in the apply that creates its database. They are generated here.
  boundary_database_passwords_generated = local.boundary_secrets_exist ? setsubtract(
    ["admin", "user"], nonsensitive(var.boundary_database_password_secret_value != null) ? ["admin"] : []
  ) : []
}

# The service's rules for a password: 15 to 32 characters, not beginning with a special character, with an
# upper case letter, a lower case letter and a number.
resource "random_password" "boundary_database" {
  for_each = local.boundary_database_passwords_generated

  length      = 32
  special     = false
  min_upper   = 2
  min_lower   = 2
  min_numeric = 2
}

resource "ibm_sm_arbitrary_secret" "boundary_database_password" {
  count = local.boundary_secrets_exist ? 1 : 0

  instance_id     = local.secrets_manager_instance_guid
  region          = var.region
  secret_group_id = ibm_sm_secret_group.boundary[0].secret_group_id
  name            = "${var.friendly_name_prefix}-${var.boundary_database_password_secret_name}"
  description     = "String value of Boundary database password."
  payload         = contains(local.boundary_database_passwords_generated, "admin") ? random_password.boundary_database["admin"].result : var.boundary_database_password_secret_value
}

resource "ibm_sm_arbitrary_secret" "boundary_database_user_password" {
  count = local.boundary_secrets_exist ? 1 : 0

  instance_id     = local.secrets_manager_instance_guid
  region          = var.region
  secret_group_id = ibm_sm_secret_group.boundary[0].secret_group_id
  name            = "${var.friendly_name_prefix}-${var.boundary_database_user_password_secret_name}"
  description     = "Password of the database user the Boundary controllers connect as."
  payload         = random_password.boundary_database["user"].result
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

resource "ibm_sm_public_certificate" "boundary_tls" {
  count = var.boundary_tls_public_cert_common_name != null ? 1 : 0

  instance_id     = local.secrets_manager_instance_guid
  region          = var.region
  secret_group_id = ibm_sm_secret_group.boundary[0].secret_group_id
  name            = "${var.friendly_name_prefix}-${var.boundary_tls_secret_name}"
  description     = "Boundary TLS certificate, private key and chain from a public certificate authority."
  common_name     = var.boundary_tls_public_cert_common_name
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
