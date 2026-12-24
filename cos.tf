# Copyright IBM Corp. 2026
# SPDX-License-Identifier: MPL-2.0

#------------------------------------------------------------------------------
# Object Storage Instance
#------------------------------------------------------------------------------
locals {
  cos_required        = var.create_snapshot_bucket || local.tfe_secrets_exist
  create_cos_instance = local.cos_required && var.cos_instance_id == null
  cos_instance_crn    = local.cos_required ? (local.create_cos_instance ? ibm_resource_instance.cos[0].id : var.cos_instance_id) : null
  # The service instance GUID is the eighth segment of its CRN.
  cos_instance_guid = var.create_snapshot_bucket ? split(":", local.cos_instance_crn)[7] : null
}

resource "ibm_resource_instance" "cos" {
  count = local.create_cos_instance ? 1 : 0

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
  kms_key_crn          = local.kms_key_crn
  force_delete         = false

  depends_on = [ibm_iam_authorization_policy.cos_kms]
}

#------------------------------------------------------------------------------
# Vault Snapshot HMAC Key
#------------------------------------------------------------------------------
# Vault writes automated snapshots through the S3 API, which Object Storage authenticates with HMAC keys only.
