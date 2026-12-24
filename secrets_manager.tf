# Copyright IBM Corp. 2026
# SPDX-License-Identifier: MPL-2.0

#------------------------------------------------------------------------------
# Secrets Manager Instance
#------------------------------------------------------------------------------
locals {
  tfe_secrets_exist = nonsensitive(anytrue([
    var.tfe_license_secret_value != null,
    var.tfe_encryption_password_secret_value != null,
    var.tfe_database_password_secret_value != null,
    var.tfe_database_user_password_secret_value != null,
    var.tfe_redis_password_secret_value != null,
    var.tfe_tls_cert_pem != null,
    var.tfe_tls_public_cert_common_name != null,
  ]))
  boundary_secrets_exist = nonsensitive(anytrue([
    var.boundary_license_secret_value != null,
    var.boundary_database_password_secret_value != null,
    var.boundary_tls_cert_pem != null,
    var.boundary_tls_public_cert_common_name != null,
  ]))
  nomad_secrets_exist = var.create_nomad_tls_self_signed || nonsensitive(anytrue([
    var.nomad_license_secret_value != null,
    var.nomad_gossip_encryption_key_secret_value != null,
  ]))
  consul_secrets_exist = nonsensitive(anytrue([
    var.consul_license_secret_value != null,
    var.consul_tls_cert_pem != null,
  ]))
  vault_secrets_exist = var.create_vault_seal_keystore || nonsensitive(anytrue([
    var.vault_license_secret_value != null,
    var.vault_tls_cert_pem != null,
    var.vault_tls_public_cert_common_name != null,
  ]))

  secrets_exist = anytrue([
    local.tfe_secrets_exist,
    local.boundary_secrets_exist,
    local.nomad_secrets_exist,
    local.consul_secrets_exist,
    local.vault_secrets_exist,
    var.create_public_certificate_configuration,
  ])

  create_secrets_manager_instance = local.secrets_exist && var.secrets_manager_instance_guid == null
  secrets_manager_instance_guid   = local.create_secrets_manager_instance ? ibm_resource_instance.secrets_manager[0].guid : var.secrets_manager_instance_guid
}

resource "ibm_resource_instance" "secrets_manager" {
  count = local.create_secrets_manager_instance ? 1 : 0

  name              = "${var.friendly_name_prefix}-secrets-manager"
  service           = "secrets-manager"
  plan              = var.secrets_manager_plan
  location          = var.region
  resource_group_id = var.resource_group_id
  service_endpoints = var.secrets_manager_service_endpoints
  parameters        = var.create_kms_key ? { kms_key = local.kms_key_crn } : null

  tags = var.common_tags

  # Provisioning takes 5 to 15 minutes; the provider default is 10.
  timeouts {
    create = "30m"
  }

  depends_on = [ibm_iam_authorization_policy.secrets_manager_kms]

  lifecycle {
    action_trigger {
      events  = [after_create]
      actions = [action.local_command.secrets_manager_wait]
    }
  }
}

# Everything this module puts in the instance waits for its address to resolve where Terraform runs.
action "local_command" "secrets_manager_wait" {
  config {
    command   = "bash"
    arguments = ["${path.module}/scripts/secrets-manager-wait.sh"]

    environment = {
      SM_HOST = "${caller.guid}.${var.secrets_manager_service_endpoints == "private" ? "private." : ""}${var.region}.secrets-manager.appdomain.cloud"
    }
  }
}
