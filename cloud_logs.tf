# Copyright IBM Corp. 2026
# SPDX-License-Identifier: MPL-2.0

#------------------------------------------------------------------------------
# Cloud Logs Instance
#------------------------------------------------------------------------------
locals {
  cloud_logs_instance_crn = var.create_cloud_logs_instance ? ibm_resource_instance.cloud_logs[0].id : var.cloud_logs_instance_crn
}

resource "ibm_resource_instance" "cloud_logs" {
  count = var.create_cloud_logs_instance ? 1 : 0

  name              = "${var.friendly_name_prefix}-${var.cloud_logs_instance_name}"
  service           = "logs"
  plan              = "standard"
  location          = var.region
  resource_group_id = var.resource_group_id

  parameters = {
    retention_period = var.cloud_logs_retention_days
  }

  tags = var.common_tags
}
