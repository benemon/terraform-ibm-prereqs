# Copyright IBM Corp. 2026
# SPDX-License-Identifier: MPL-2.0

#------------------------------------------------------------------------------
# Key Protect Instance
#------------------------------------------------------------------------------
locals {
  kms_key_crn = var.create_kms_key ? ibm_kms_key.this[0].crn : null

  create_key_protect_instance = var.create_kms_key && var.key_protect_instance_guid == null && !var.create_vault_seal_keystore

  # A Key Protect Dedicated instance, when there is one, also holds the root key, so that no second instance is paid for.
  key_protect_instance_guid = var.create_kms_key ? (
    var.create_vault_seal_keystore ? local.key_protect_dedicated_instance_guid : (
      local.create_key_protect_instance ? ibm_resource_instance.key_protect[0].guid : var.key_protect_instance_guid
    )
  ) : null

  # An authorization that names only the Key Protect instance can exist once, so it is created with the
  # instance and an existing instance must already have it.
  key_protect_instance_created = local.create_key_protect_instance || (var.create_kms_key && local.create_key_protect_dedicated_instance)
}

resource "ibm_resource_instance" "key_protect" {
  count = local.create_key_protect_instance ? 1 : 0

  name              = "${var.friendly_name_prefix}-key-protect"
  service           = "kms"
  plan              = "tiered-pricing"
  location          = var.region
  resource_group_id = var.resource_group_id

  tags = var.common_tags
}

#------------------------------------------------------------------------------
# Root Key
#------------------------------------------------------------------------------
resource "ibm_kms_key" "this" {
  count = var.create_kms_key ? 1 : 0

  instance_id  = local.key_protect_instance_guid
  key_name     = "${var.friendly_name_prefix}-${var.kms_key_name}"
  standard_key = false
  force_delete = var.kms_key_force_delete

  # The crypto units of a Dedicated instance are initialised by an action on its creation.
  depends_on = [ibm_resource_instance.key_protect_dedicated]
}

resource "ibm_kms_key_alias" "this" {
  count = var.create_kms_key && var.kms_key_alias != null ? 1 : 0

  instance_id = local.key_protect_instance_guid
  key_id      = ibm_kms_key.this[0].key_id
  alias       = var.kms_key_alias
}

resource "ibm_kms_key_policies" "this" {
  count = var.create_kms_key && var.kms_key_rotation_interval_month != null ? 1 : 0

  instance_id = local.key_protect_instance_guid
  key_id      = ibm_kms_key.this[0].key_id

  rotation {
    interval_month = var.kms_key_rotation_interval_month
  }
}

#------------------------------------------------------------------------------
# Service Authorizations
#------------------------------------------------------------------------------
resource "ibm_iam_authorization_policy" "block_storage_kms" {
  count = local.key_protect_instance_created && var.kms_authorize_block_storage ? 1 : 0

  source_service_name         = "server-protect"
  target_service_name         = "kms"
  target_resource_instance_id = local.key_protect_instance_guid
  roles                       = ["Reader"]
  description                 = "Allow VPC block storage to use the ${var.friendly_name_prefix} Key Protect instance."
}

# AuthorizationDelegator lets the database service pass the key on to the backup service.
resource "ibm_iam_authorization_policy" "databases_kms" {
  count = local.key_protect_instance_created && var.kms_authorize_databases ? 1 : 0

  source_service_name         = "databases-for-postgresql"
  source_resource_group_id    = var.resource_group_id
  target_service_name         = "kms"
  target_resource_instance_id = local.key_protect_instance_guid
  roles                       = ["Reader", "Authorization Delegator"]
  description                 = "Allow Databases for PostgreSQL deployments in the resource group to use the ${var.friendly_name_prefix} Key Protect instance."
}

resource "ibm_iam_authorization_policy" "cos_kms" {
  count = var.create_kms_key && local.create_cos_instance ? 1 : 0

  source_service_name         = "cloud-object-storage"
  source_resource_instance_id = ibm_resource_instance.cos[0].guid
  target_service_name         = "kms"
  target_resource_instance_id = local.key_protect_instance_guid
  roles                       = ["Reader"]
  description                 = "Allow the ${var.friendly_name_prefix} Object Storage instance to use the ${var.friendly_name_prefix} Key Protect instance."
}

# Secrets Manager reads the key while it is being provisioned, so the source cannot be the instance itself.
resource "ibm_iam_authorization_policy" "secrets_manager_kms" {
  count = var.create_kms_key && local.create_secrets_manager_instance ? 1 : 0

  source_service_name         = "secrets-manager"
  source_resource_group_id    = var.resource_group_id
  target_service_name         = "kms"
  target_resource_instance_id = local.key_protect_instance_guid
  roles                       = ["Reader"]
  description                 = "Allow Secrets Manager instances in the resource group to use the ${var.friendly_name_prefix} Key Protect instance."
}
