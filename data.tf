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

#------------------------------------------------------------------------------
# IBM Cloud Stock Images
#------------------------------------------------------------------------------
data "ibm_is_images" "stock" {
  visibility = "public"
  status     = "available"
}

locals {
  vsi_image_os = var.vsi_host_distribution == "rhel" ? "red-9-amd64" : "ubuntu-24-04-amd64"

  # Stock image names end in version and build numbers, e.g. ibm-redhat-9-8-minimal-amd64-6. The numbers are
  # zero-padded so that the newest image sorts last.
  vsi_images = {
    for image in data.ibm_is_images.stock.images :
    join("-", [for number in regexall("[0-9]+", image.name) : format("%05d", tonumber(number))]) => image.id
    if image.os == local.vsi_image_os
  }
  vsi_image_id = local.vsi_images[reverse(sort(keys(local.vsi_images)))[0]]
}
