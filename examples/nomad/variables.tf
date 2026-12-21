# Copyright IBM Corp. 2026
# SPDX-License-Identifier: MPL-2.0

#------------------------------------------------------------------------------
# Common
#------------------------------------------------------------------------------
variable "friendly_name_prefix" {
  type        = string
  description = "Friendly name prefix used for naming IBM Cloud resources."
}

variable "common_tags" {
  type        = list(string)
  description = "List of common tags for all taggable IBM Cloud resources. IBM Cloud stores tags in lowercase."
  default     = []

  validation {
    condition     = alltrue([for tag in var.common_tags : tag == lower(tag)])
    error_message = "`common_tags` must be lowercase. IBM Cloud lowercases tags, which shows as a change on every plan."
  }
}

variable "region" {
  type        = string
  description = "IBM Cloud region to create resources in."
}

variable "resource_group_id" {
  type        = string
  description = "ID of the resource group to create resources in."
}

#------------------------------------------------------------------------------
# Networking
#------------------------------------------------------------------------------
variable "create_vpc" {
  type        = bool
  description = "Boolean to create a VPC."
  default     = false
}

variable "vpc_address_prefix_cidrs" {
  type        = list(string)
  description = "List of address prefix CIDR ranges to create in VPC, one per zone, in zone order."
  default     = []
}

variable "subnet_cidrs" {
  type        = list(string)
  description = "List of subnet CIDR ranges to create in VPC. Subnets are placed in zones in order, and each must be within the address prefix of its zone."
  default     = []
}

variable "create_bastion" {
  type        = bool
  description = "Boolean to create a bastion virtual server instance."
  default     = false
}

variable "vsi_host_distribution" {
  type        = string
  description = "Base distribution to use when resolving the module's shared virtual server image output. Valid values are `rhel` and `ubuntu`."
  default     = "rhel"

  validation {
    condition     = contains(["rhel", "ubuntu"], var.vsi_host_distribution)
    error_message = "`vsi_host_distribution` must be either `rhel` or `ubuntu`."
  }
}

variable "bastion_cidr_allow_ingress_ssh" {
  type        = list(string)
  description = "List of source CIDR ranges to allow inbound to bastion on port 22 (SSH)."
  default     = []
}

#------------------------------------------------------------------------------
# SSH Key
#------------------------------------------------------------------------------
variable "create_ssh_key" {
  type        = bool
  description = "Boolean to create a VPC SSH key."
  default     = false
}

variable "ssh_public_key" {
  type        = string
  description = "Public key material for VPC SSH key."
  default     = null

  validation {
    condition     = var.create_ssh_key ? var.ssh_public_key != null : true
    error_message = "`ssh_public_key` must be set when `create_ssh_key` is `true`."
  }
}

#------------------------------------------------------------------------------
# Key Protect
#------------------------------------------------------------------------------
variable "create_kms_key" {
  type        = bool
  description = "Boolean to create a Key Protect root key."
  default     = false
}

variable "kms_key_alias" {
  type        = string
  description = "Alias for Key Protect root key."
  default     = null
}

variable "kms_key_rotation_interval_month" {
  type        = number
  description = "Interval in months at which Key Protect rotates the root key. Must be between 1 and 12. Once set, a rotation policy cannot be removed with Terraform."
  default     = null

  validation {
    condition     = var.kms_key_rotation_interval_month == null ? true : var.kms_key_rotation_interval_month >= 1 && var.kms_key_rotation_interval_month <= 12
    error_message = "`kms_key_rotation_interval_month` must be between 1 and 12."
  }
}

#------------------------------------------------------------------------------
# Secrets Manager Prereq Secrets
#------------------------------------------------------------------------------
variable "nomad_license_secret_value" {
  type        = string
  description = "Raw contents of the Nomad license file to create as Secrets Manager secret."
  default     = null
  sensitive   = true
}

variable "nomad_gossip_encryption_key_secret_value" {
  type        = string
  description = "Value of Nomad gossip encryption key to create as Secrets Manager secret."
  default     = null
  sensitive   = true
}

#------------------------------------------------------------------------------
# Nomad TLS
#------------------------------------------------------------------------------
variable "create_nomad_tls_self_signed" {
  type        = bool
  description = "Boolean to create Nomad TLS certificates."
  default     = false
}

variable "nomad_region" {
  type        = string
  description = "The configured Nomad region. This can match the IBM Cloud region resources are deployed in or could be different."
  default     = null
}

variable "nomad_fqdn" {
  type        = string
  description = "Fully qualified domain name (FQDN) of the Nomad environment."
  default     = null
}
