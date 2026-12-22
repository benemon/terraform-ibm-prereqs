# Copyright IBM Corp. 2026
# SPDX-License-Identifier: MPL-2.0

#------------------------------------------------------------------------------
# Object Storage Instance
#------------------------------------------------------------------------------
locals {
  cos_instance_crn = var.create_snapshot_bucket ? (var.create_cos_instance ? ibm_resource_instance.cos[0].id : var.cos_instance_id) : null
  # The service instance GUID is the eighth segment of its CRN.
  cos_instance_guid = var.create_snapshot_bucket ? split(":", local.cos_instance_crn)[7] : null
}

resource "ibm_resource_instance" "cos" {
  count = var.create_snapshot_bucket && var.create_cos_instance ? 1 : 0

  name              = "${var.friendly_name_prefix}-cos"
  service           = "cloud-object-storage"
  plan              = "standard"
  location          = "global"
  resource_group_id = var.resource_group_id

  tags = var.common_tags
}

#------------------------------------------------------------------------------
# Snapshot Bucket
#------------------------------------------------------------------------------
resource "ibm_cos_bucket" "snapshot" {
  count = var.create_snapshot_bucket ? 1 : 0

  bucket_name          = "${var.friendly_name_prefix}-snapshot-${var.region}-${substr(local.cos_instance_guid, 0, 8)}"
  resource_instance_id = local.cos_instance_crn
  region_location      = var.region
  storage_class        = "standard"
  kms_key_crn          = var.create_kms_key ? ibm_kms_key.this[0].crn : null
  force_delete         = false

  depends_on = [ibm_iam_authorization_policy.cos_kms]
}

#------------------------------------------------------------------------------
# Vault Snapshot HMAC Key
#------------------------------------------------------------------------------
# Vault writes automated snapshots through the S3 API, which Object Storage authenticates with HMAC keys only.
resource "ibm_iam_service_id" "vault_snapshot" {
  count = var.create_vault_snapshot_hmac_key ? 1 : 0

  name        = "${var.friendly_name_prefix}-vault-snapshot"
  description = "Identity Vault automated snapshots use to write to the ${var.friendly_name_prefix} snapshot bucket."

  tags = var.common_tags
}

resource "ibm_iam_service_policy" "vault_snapshot" {
  count = var.create_vault_snapshot_hmac_key ? 1 : 0

  iam_id = ibm_iam_service_id.vault_snapshot[0].iam_id
  roles  = ["Writer"]

  resources {
    service              = "cloud-object-storage"
    resource_instance_id = local.cos_instance_guid
    resource_type        = "bucket"
    resource             = ibm_cos_bucket.snapshot[0].bucket_name
  }
}

resource "ibm_resource_key" "vault_snapshot" {
  count = var.create_vault_snapshot_hmac_key ? 1 : 0

  name                 = "${var.friendly_name_prefix}-vault-snapshot"
  resource_instance_id = local.cos_instance_crn
  # Any other role is granted on the whole instance; access comes from the bucket policy alone.
  role = "NONE"

  parameters = {
    HMAC          = true
    serviceid_crn = ibm_iam_service_id.vault_snapshot[0].crn
  }
}

resource "ibm_sm_arbitrary_secret" "vault_snapshot_hmac_key" {
  count = var.create_vault_snapshot_hmac_key ? 1 : 0

  instance_id     = local.secrets_manager_instance_guid
  region          = var.region
  secret_group_id = ibm_sm_secret_group.vault[0].secret_group_id
  name            = "${var.friendly_name_prefix}-${var.vault_snapshot_hmac_key_secret_name}"
  description     = "HMAC access key ID and secret access key for Vault automated snapshots, as JSON."
  payload = jsonencode({
    access_key_id     = ibm_resource_key.vault_snapshot[0].credentials["cos_hmac_keys.access_key_id"]
    secret_access_key = ibm_resource_key.vault_snapshot[0].credentials["cos_hmac_keys.secret_access_key"]
  })
}
