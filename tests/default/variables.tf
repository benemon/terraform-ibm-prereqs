# Copyright IBM Corp. 2026
# SPDX-License-Identifier: MPL-2.0

variable "region" {
  type        = string
  description = "IBM Cloud region to run the test in."
}

variable "resource_group_id" {
  type        = string
  description = "ID of the resource group to run the test in."
}

variable "bastion_image_id" {
  type        = string
  description = "ID of an image in `region` for the bastion instance."
}

variable "bastion_cidr_allow_ingress_ssh" {
  type        = list(string)
  description = "List of source CIDR ranges to allow inbound to bastion on port 22 (SSH)."
}

variable "secrets_manager_plan" {
  type        = string
  description = "Plan of the Secrets Manager instance."
  default     = "trial"
}

variable "create_vault_seal_keystore" {
  type        = bool
  description = "Boolean to include the Key Protect Dedicated keystore, which needs the `ibmcloud` CLI where the test runs."
  default     = false
}

variable "key_protect_dedicated_key_directory" {
  type        = string
  description = "Directory for the Key Protect Dedicated key files when `create_vault_seal_keystore` is `true`."
  default     = null
}
