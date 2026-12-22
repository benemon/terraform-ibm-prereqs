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
variable "vault_license_secret_value" {
  type        = string
  description = "Raw contents of the Vault license file to create as Secrets Manager secret."
  default     = null
  sensitive   = true
}

variable "vault_tls_cert_pem" {
  type        = string
  description = "Vault TLS certificate in PEM format to create as Secrets Manager imported certificate."
  default     = null
  sensitive   = true
}

variable "vault_tls_privkey_pem" {
  type        = string
  description = "Vault TLS private key in PEM format, stored with the Vault TLS certificate."
  default     = null
  sensitive   = true
}

variable "vault_tls_ca_bundle_pem" {
  type        = string
  description = "Vault TLS CA bundle in PEM format, stored with the Vault TLS certificate."
  default     = null
  sensitive   = true
}

#------------------------------------------------------------------------------
# Key Protect Dedicated (Vault seal)
#------------------------------------------------------------------------------
variable "create_vault_seal_keystore" {
  type        = bool
  description = "Boolean to create a PKCS #11 keystore for the Vault seal on a Key Protect Dedicated instance. Requires the `ibmcloud` CLI with the `key-protect` plug-in, `bash`, `jq` and `script` where Terraform runs."
  default     = false
}

variable "key_protect_dedicated_key_directory" {
  type        = string
  description = "Path of a directory that persists between runs, where the administrator signature key and master key share files of the Key Protect Dedicated instance are written, or were written when an existing instance was created. Losing these files loses control of the crypto units."
  default     = null

  validation {
    condition     = var.create_vault_seal_keystore ? var.key_protect_dedicated_key_directory != null : true
    error_message = "`key_protect_dedicated_key_directory` must be set when `create_vault_seal_keystore` is `true`."
  }
}

#------------------------------------------------------------------------------
# Object Storage
#------------------------------------------------------------------------------
variable "create_snapshot_bucket" {
  type        = bool
  description = "Boolean to create an Object Storage bucket for snapshots."
  default     = false
}

variable "create_vault_snapshot_hmac_key" {
  type        = bool
  description = "Boolean to create HMAC credentials with write access to the snapshot bucket and store them in the Vault secret group, for Vault automated snapshots. Only valid when `create_snapshot_bucket` is `true`."
  default     = false
}
