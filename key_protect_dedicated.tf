# Copyright IBM Corp. 2026
# SPDX-License-Identifier: MPL-2.0

#------------------------------------------------------------------------------
# Key Protect Dedicated Instance
#------------------------------------------------------------------------------
locals {
  create_key_protect_dedicated_instance = var.create_vault_seal_keystore && var.key_protect_dedicated_instance_guid == null

  key_protect_dedicated_instance_guid = var.create_vault_seal_keystore ? (
    local.create_key_protect_dedicated_instance ? ibm_resource_instance.key_protect_dedicated[0].guid : var.key_protect_dedicated_instance_guid
  ) : null
  key_protect_dedicated_endpoints = var.create_vault_seal_keystore ? (
    local.create_key_protect_dedicated_instance ? ibm_resource_instance.key_protect_dedicated[0].extensions : data.ibm_resource_instance.key_protect_dedicated[0].extensions
  ) : null

  vault_seal_keystore_name = "${var.friendly_name_prefix}-vault-seal"
}

resource "random_password" "key_protect_dedicated" {
  for_each = local.create_key_protect_dedicated_instance ? toset(["admin", "keyshare"]) : []

  length  = 32
  special = false
}

# The provider has no resource for PKCS #11 keystores, and ibm_kms_cryptounits does not load its native library
# in provider 2.12.0, so the crypto units and the keystore are set up by the ibmcloud CLI from actions.
resource "ibm_resource_instance" "key_protect_dedicated" {
  count = local.create_key_protect_dedicated_instance ? 1 : 0

  name              = "${var.friendly_name_prefix}-key-protect-dedicated"
  service           = "kms"
  plan              = "dedicated"
  location          = var.region
  resource_group_id = var.resource_group_id

  parameters = {
    crypto_units = var.key_protect_dedicated_crypto_units
  }

  tags = var.common_tags

  lifecycle {
    action_trigger {
      events  = [after_create]
      actions = [action.local_command.key_protect_dedicated_init]
    }
  }
}

action "local_command" "key_protect_dedicated_init" {
  config {
    command   = "bash"
    arguments = ["${path.module}/scripts/kpd-init.sh"]
    stdin     = jsonencode({ for name, password in random_password.key_protect_dedicated : name => password.result })

    environment = {
      KP_INSTANCE_ID = caller.guid
      KP_TARGET_ADDR = caller.extensions["endpoints.public"]
      KEY_DIR        = var.key_protect_dedicated_key_directory
      CRYPTO_UNITS   = var.key_protect_dedicated_crypto_units
    }
  }
}

data "ibm_resource_instance" "key_protect_dedicated" {
  count = var.create_vault_seal_keystore && var.key_protect_dedicated_instance_guid != null ? 1 : 0

  identifier = var.key_protect_dedicated_instance_guid
}

#------------------------------------------------------------------------------
# Vault Seal Keystore
#------------------------------------------------------------------------------
resource "random_password" "vault_seal_keystore" {
  for_each = var.create_vault_seal_keystore ? toset(["so", "so_temporary", "user", "user_temporary"]) : []

  length  = 32
  special = false
}

# Carries the keystore's lifecycle: created after the instance is initialised, removed before it is deleted.
resource "terraform_data" "vault_seal_keystore" {
  count = var.create_vault_seal_keystore ? 1 : 0

  input = {
    instance_guid = local.key_protect_dedicated_instance_guid
    api_endpoint  = local.key_protect_dedicated_endpoints["endpoints.public"]
    name          = local.vault_seal_keystore_name
  }

  lifecycle {
    action_trigger {
      events  = [after_create]
      actions = [action.local_command.vault_seal_keystore_create]
    }
    action_trigger {
      events  = [before_destroy]
      actions = [action.local_command.vault_seal_keystore_delete]
    }
  }
}

action "local_command" "vault_seal_keystore_create" {
  config {
    command   = "bash"
    arguments = ["${path.module}/scripts/kpd-keystore-create.sh"]
    stdin     = jsonencode({ for name, password in random_password.vault_seal_keystore : name => password.result })

    environment = {
      KP_INSTANCE_ID = caller.output.instance_guid
      KP_TARGET_ADDR = caller.output.api_endpoint
      KEY_DIR        = var.key_protect_dedicated_key_directory
      KEYSTORE_NAME  = caller.output.name
      KEYSTORE_LABEL = "vault-seal"
    }
  }
}

action "local_command" "vault_seal_keystore_delete" {
  config {
    command   = "bash"
    arguments = ["${path.module}/scripts/kpd-keystore-delete.sh"]

    environment = {
      KP_INSTANCE_ID = caller.output.instance_guid
      KP_TARGET_ADDR = caller.output.api_endpoint
      KEY_DIR        = var.key_protect_dedicated_key_directory
      KEYSTORE_NAME  = caller.output.name
    }
  }
}

data "local_command" "vault_seal_keystore" {
  count = var.create_vault_seal_keystore ? 1 : 0

  command = "bash"
  arguments = [
    "${path.module}/scripts/kpd-keystore.sh",
    terraform_data.vault_seal_keystore[0].output.instance_guid,
    terraform_data.vault_seal_keystore[0].output.api_endpoint,
    terraform_data.vault_seal_keystore[0].output.name,
  ]

  lifecycle {
    postcondition {
      condition     = jsondecode(self.stdout).id != ""
      error_message = "The Vault seal keystore was not found. The setup action may have failed; see the README for recovery."
    }
  }
}

#------------------------------------------------------------------------------
# Vault Seal Service ID
#------------------------------------------------------------------------------
resource "ibm_iam_service_id" "vault_seal" {
  count = var.create_vault_seal_keystore ? 1 : 0

  name        = "${var.friendly_name_prefix}-vault-seal"
  description = "Identity the Vault PKCS #11 seal uses to reach the ${var.friendly_name_prefix} Key Protect Dedicated keystore."

  tags = var.common_tags
}

resource "ibm_iam_service_policy" "vault_seal" {
  count = var.create_vault_seal_keystore ? 1 : 0

  iam_id = ibm_iam_service_id.vault_seal[0].iam_id
  roles  = ["Writer"]

  resources {
    service              = "kms"
    resource_instance_id = local.key_protect_dedicated_instance_guid
  }
}

resource "ibm_iam_service_api_key" "vault_seal" {
  count = var.create_vault_seal_keystore ? 1 : 0

  name           = "${var.friendly_name_prefix}-vault-seal"
  iam_service_id = ibm_iam_service_id.vault_seal[0].iam_id
}

#------------------------------------------------------------------------------
# Vault Seal Secrets
#------------------------------------------------------------------------------
resource "ibm_sm_arbitrary_secret" "vault_seal_pin" {
  count = var.create_vault_seal_keystore ? 1 : 0

  instance_id     = local.secrets_manager_instance_guid
  region          = var.region
  secret_group_id = ibm_sm_secret_group.vault[0].secret_group_id
  name            = "${var.friendly_name_prefix}-${var.vault_seal_pin_secret_name}"
  description     = "PIN of the normal user of the Vault seal PKCS #11 keystore."
  payload         = random_password.vault_seal_keystore["user"].result
}

resource "ibm_sm_arbitrary_secret" "vault_seal_api_key" {
  count = var.create_vault_seal_keystore ? 1 : 0

  instance_id     = local.secrets_manager_instance_guid
  region          = var.region
  secret_group_id = ibm_sm_secret_group.vault[0].secret_group_id
  name            = "${var.friendly_name_prefix}-${var.vault_seal_api_key_secret_name}"
  description     = "API key of the service ID the Vault PKCS #11 seal uses."
  payload         = ibm_iam_service_api_key.vault_seal[0].apikey
}
