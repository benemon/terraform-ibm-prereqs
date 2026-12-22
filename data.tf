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
  # The base images of each distribution, e.g. red-10-amd64 and ubuntu-26-04-amd64, not the SAP or AI variants.
  vsi_image_os_pattern = var.vsi_host_distribution == "rhel" ? "^red-[0-9]+-amd64$" : "^ubuntu-[0-9]+-[0-9]+-amd64$"

  # Stock image names end in version and build numbers, e.g. ibm-redhat-10-2-minimal-amd64-4. The numbers are
  # zero-padded so that the newest image of the newest release sorts last.
  vsi_images = {
    for image in data.ibm_is_images.stock.images :
    join("-", [for number in regexall("[0-9]+", image.name) : format("%05d", tonumber(number))]) => image.id
    if can(regex(local.vsi_image_os_pattern, image.os))
  }
  vsi_image_id = local.vsi_images[reverse(sort(keys(local.vsi_images)))[0]]
}
