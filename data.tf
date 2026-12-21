# Copyright IBM Corp. 2026
# SPDX-License-Identifier: MPL-2.0

#------------------------------------------------------------------------------
# IBM Cloud Zones
#------------------------------------------------------------------------------
data "ibm_is_zones" "this" {
  region = var.region
}

locals {
  # Subnets and address prefixes are placed by position in this list, so it must not change with zone health.
  zones = sort(data.ibm_is_zones.this.zones)
}
