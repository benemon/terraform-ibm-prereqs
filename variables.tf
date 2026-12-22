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

variable "vpc_id" {
  type        = string
  description = "ID of existing VPC to create the bastion in when `create_vpc` is `false`."
  default     = null

  validation {
    condition     = var.create_bastion && !var.create_vpc ? var.vpc_id != null : true
    error_message = "`vpc_id` must be set when `create_bastion` is `true` and `create_vpc` is `false`."
  }
}

variable "vpc_name" {
  type        = string
  description = "Name of VPC."
  default     = "vpc"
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

variable "create_public_gateways" {
  type        = bool
  description = "Boolean to create a public gateway in each zone that has a subnet and attach it to the subnets of that zone, for outbound internet access."
  default     = true
}

variable "create_bastion" {
  type        = bool
  description = "Boolean to create a bastion virtual server instance."
  default     = false
}

variable "bastion_image_id" {
  type        = string
  description = "Custom image ID for the bastion instance. Defaults to the stock image for `vsi_host_distribution`."
  default     = null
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

variable "bastion_profile" {
  type        = string
  description = "Instance profile for the bastion instance."
  default     = "bx2-2x8"
}

variable "bastion_subnet_id" {
  type        = string
  description = "ID of subnet to create the bastion instance in. Defaults to the first subnet this module creates."
  default     = null

  validation {
    condition     = var.create_bastion && !var.create_vpc ? var.bastion_subnet_id != null : true
    error_message = "`bastion_subnet_id` must be set when `create_bastion` is `true` and `create_vpc` is `false`."
  }
}

variable "bastion_ssh_key_ids" {
  type        = list(string)
  description = "List of existing VPC SSH key IDs for the bastion instance. Defaults to the SSH key this module creates."
  default     = null

  validation {
    condition     = var.create_bastion && !var.create_ssh_key ? var.bastion_ssh_key_ids != null : true
    error_message = "`bastion_ssh_key_ids` must be set when `create_bastion` is `true` and `create_ssh_key` is `false`."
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

variable "ssh_key_name" {
  type        = string
  description = "Name of VPC SSH key."
  default     = "ssh-key"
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

variable "create_key_protect_instance" {
  type        = bool
  description = "Boolean to create a Key Protect instance for the root key. Only valid when `create_kms_key` is `true`. Ignored when `create_vault_seal_keystore` is `true`: the root key is then created in the Key Protect Dedicated instance."
  default     = true
}

variable "key_protect_instance_guid" {
  type        = string
  description = "GUID of existing Key Protect instance to create the root key in when `create_key_protect_instance` is `false`."
  default     = null

  validation {
    condition     = var.create_kms_key && !var.create_vault_seal_keystore ? var.create_key_protect_instance != (var.key_protect_instance_guid != null) : true
    error_message = "Set `key_protect_instance_guid` when `create_key_protect_instance` is `false`, and leave it `null` when `create_key_protect_instance` is `true`."
  }

  validation {
    condition     = var.create_vault_seal_keystore ? var.key_protect_instance_guid == null : true
    error_message = "`key_protect_instance_guid` must be `null` when `create_vault_seal_keystore` is `true`: the root key is created in the Key Protect Dedicated instance."
  }
}

variable "kms_key_name" {
  type        = string
  description = "Name of Key Protect root key."
  default     = "root-key"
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

variable "kms_key_force_delete" {
  type        = bool
  description = "Boolean to delete the root key even when resources are still registered against it. A deleted Secrets Manager instance stays registered for the seven days IBM Cloud keeps it in reclamation, so `false` blocks `terraform destroy` until the reclamation is finalised."
  default     = true
}

variable "kms_authorize_block_storage" {
  type        = bool
  description = "Boolean to authorize VPC block storage to use the Key Protect instance this module creates, so that volumes can be encrypted with the root key. An existing instance must already be authorized."
  default     = true
}

#------------------------------------------------------------------------------
# Key Protect Dedicated (Vault seal)
#------------------------------------------------------------------------------
variable "create_vault_seal_keystore" {
  type        = bool
  description = "Boolean to create a PKCS #11 keystore for the Vault seal on a Key Protect Dedicated instance. Requires the `ibmcloud` CLI with the `key-protect` plug-in, `bash`, `jq` and `script` where Terraform runs."
  default     = false
}

variable "create_key_protect_dedicated_instance" {
  type        = bool
  description = "Boolean to create a Key Protect Dedicated instance for the Vault seal keystore. Only valid when `create_vault_seal_keystore` is `true`."
  default     = true
}

variable "key_protect_dedicated_instance_guid" {
  type        = string
  description = "GUID of existing, initialised Key Protect Dedicated instance to create the Vault seal keystore in when `create_key_protect_dedicated_instance` is `false`. `key_protect_dedicated_key_directory` must hold the key files written when that instance was created. An instance holds up to five keystores."
  default     = null

  validation {
    condition     = var.create_vault_seal_keystore ? var.create_key_protect_dedicated_instance != (var.key_protect_dedicated_instance_guid != null) : true
    error_message = "Set `key_protect_dedicated_instance_guid` when `create_key_protect_dedicated_instance` is `false`, and leave it `null` when `create_key_protect_dedicated_instance` is `true`."
  }
}

variable "key_protect_dedicated_crypto_units" {
  type        = number
  description = "Number of crypto units for the Key Protect Dedicated instance. Cannot be changed after creation."
  default     = 2

  validation {
    condition     = contains([2, 3], var.key_protect_dedicated_crypto_units)
    error_message = "`key_protect_dedicated_crypto_units` must be `2` or `3`."
  }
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

variable "vault_seal_pin_secret_name" {
  type        = string
  description = "Name of Secrets Manager secret for the PIN of the Vault seal keystore user."
  default     = "vault-seal-pin"
}

variable "vault_seal_api_key_secret_name" {
  type        = string
  description = "Name of Secrets Manager secret for the API key of the Vault seal service ID."
  default     = "vault-seal-api-key"
}

#------------------------------------------------------------------------------
# Secrets Manager
#------------------------------------------------------------------------------
variable "create_secrets_manager_instance" {
  type        = bool
  description = "Boolean to create a Secrets Manager instance when any secret value is set."
  default     = true
}

variable "secrets_manager_instance_guid" {
  type        = string
  description = "GUID of existing Secrets Manager instance to create secrets in when `create_secrets_manager_instance` is `false`. Must be in `region`."
  default     = null

  validation {
    condition     = !(var.create_secrets_manager_instance && var.secrets_manager_instance_guid != null)
    error_message = "`secrets_manager_instance_guid` must be `null` when `create_secrets_manager_instance` is `true`."
  }
}

variable "secrets_manager_plan" {
  type        = string
  description = "Plan of the Secrets Manager instance. An account can have one `trial` instance."
  default     = "standard"
}

variable "secrets_manager_service_endpoints" {
  type        = string
  description = "Service endpoints of the Secrets Manager instance. `private` is not reachable from outside IBM Cloud, where Terraform usually runs."
  default     = "public-and-private"

  validation {
    condition     = contains(["public-and-private", "private", "public"], var.secrets_manager_service_endpoints)
    error_message = "`secrets_manager_service_endpoints` must be `public-and-private`, `private` or `public`."
  }
}

#------------------------------------------------------------------------------
# TFE Secrets Manager
#------------------------------------------------------------------------------
variable "tfe_license_secret_name" {
  type        = string
  description = "Name of Secrets Manager secret for TFE license."
  default     = "tfe-license"
}

variable "tfe_license_secret_value" {
  type        = string
  description = "Raw contents of the TFE license file to create as Secrets Manager secret."
  default     = null
  sensitive   = true
}

variable "tfe_encryption_password_secret_name" {
  type        = string
  description = "Name of Secrets Manager secret for TFE encryption password."
  default     = "tfe-encryption-password"
}

variable "tfe_encryption_password_secret_value" {
  type        = string
  description = "Value of TFE encryption password to create as Secrets Manager secret."
  default     = null
  sensitive   = true
}

variable "tfe_database_password_secret_name" {
  type        = string
  description = "Name of Secrets Manager secret for TFE database password."
  default     = "tfe-database-password"
}

variable "tfe_database_password_secret_value" {
  type        = string
  description = "Value of TFE database password to create as Secrets Manager secret."
  default     = null
  sensitive   = true
}

variable "tfe_redis_password_secret_name" {
  type        = string
  description = "Name of Secrets Manager secret for TFE Redis password."
  default     = "tfe-redis-password"
}

variable "tfe_redis_password_secret_value" {
  type        = string
  description = "Value of TFE Redis password to create as Secrets Manager secret."
  default     = null
  sensitive   = true
}

variable "tfe_tls_secret_name" {
  type        = string
  description = "Name of Secrets Manager imported certificate secret for TFE TLS."
  default     = "tfe-tls"
}

variable "tfe_tls_cert_pem" {
  type        = string
  description = "TFE TLS certificate in PEM format to create as Secrets Manager imported certificate."
  default     = null
  sensitive   = true
}

variable "tfe_tls_privkey_pem" {
  type        = string
  description = "TFE TLS private key in PEM format, stored with the TFE TLS certificate."
  default     = null
  sensitive   = true
}

variable "tfe_tls_ca_bundle_pem" {
  type        = string
  description = "TFE TLS CA bundle in PEM format, stored with the TFE TLS certificate."
  default     = null
  sensitive   = true
}

#------------------------------------------------------------------------------
# Boundary Secrets Manager
#------------------------------------------------------------------------------
variable "boundary_license_secret_name" {
  type        = string
  description = "Name of Secrets Manager secret for Boundary license."
  default     = "boundary-license"
}

variable "boundary_license_secret_value" {
  type        = string
  description = "Raw contents of the Boundary license file to create as Secrets Manager secret."
  default     = null
  sensitive   = true
}

variable "boundary_database_password_secret_name" {
  type        = string
  description = "Name of Secrets Manager secret for Boundary database password."
  default     = "boundary-database-password"
}

variable "boundary_database_password_secret_value" {
  type        = string
  description = "Value of Boundary database password to create as Secrets Manager secret."
  default     = null
  sensitive   = true
}

variable "boundary_tls_secret_name" {
  type        = string
  description = "Name of Secrets Manager imported certificate secret for Boundary TLS."
  default     = "boundary-tls"
}

variable "boundary_tls_cert_pem" {
  type        = string
  description = "Boundary TLS certificate in PEM format to create as Secrets Manager imported certificate."
  default     = null
  sensitive   = true
}

variable "boundary_tls_privkey_pem" {
  type        = string
  description = "Boundary TLS private key in PEM format, stored with the Boundary TLS certificate."
  default     = null
  sensitive   = true
}

variable "boundary_tls_ca_bundle_pem" {
  type        = string
  description = "Boundary TLS CA bundle in PEM format, stored with the Boundary TLS certificate."
  default     = null
  sensitive   = true
}

#------------------------------------------------------------------------------
# Nomad Secrets Manager
#------------------------------------------------------------------------------
variable "nomad_license_secret_name" {
  type        = string
  description = "Name of Secrets Manager secret for Nomad license."
  default     = "nomad-license"
}

variable "nomad_license_secret_value" {
  type        = string
  description = "Raw contents of the Nomad license file to create as Secrets Manager secret."
  default     = null
  sensitive   = true
}

variable "nomad_gossip_encryption_key_secret_name" {
  type        = string
  description = "Name of Secrets Manager secret for Nomad gossip encryption key."
  default     = "nomad-gossip"
}

variable "nomad_gossip_encryption_key_secret_value" {
  type        = string
  description = "Value of Nomad gossip encryption key to create as Secrets Manager secret."
  default     = null
  sensitive   = true
}

variable "nomad_tls_secret_name" {
  type        = string
  description = "Name of Secrets Manager imported certificate secret for Nomad TLS. Created when `create_nomad_tls_self_signed` is `true`."
  default     = "nomad-tls"
}

#------------------------------------------------------------------------------
# Consul Secrets Manager
#------------------------------------------------------------------------------
variable "consul_license_secret_name" {
  type        = string
  description = "Name of Secrets Manager secret for Consul license."
  default     = "consul-license"
}

variable "consul_license_secret_value" {
  type        = string
  description = "Raw contents of the Consul license file to create as Secrets Manager secret."
  default     = null
  sensitive   = true
}

variable "consul_tls_secret_name" {
  type        = string
  description = "Name of Secrets Manager imported certificate secret for Consul TLS."
  default     = "consul-tls"
}

variable "consul_tls_cert_pem" {
  type        = string
  description = "Consul TLS certificate in PEM format to create as Secrets Manager imported certificate."
  default     = null
  sensitive   = true
}

variable "consul_tls_privkey_pem" {
  type        = string
  description = "Consul TLS private key in PEM format, stored with the Consul TLS certificate."
  default     = null
  sensitive   = true
}

variable "consul_tls_ca_bundle_pem" {
  type        = string
  description = "Consul TLS CA bundle in PEM format, stored with the Consul TLS certificate."
  default     = null
  sensitive   = true
}

#------------------------------------------------------------------------------
# Vault Secrets Manager
#------------------------------------------------------------------------------
variable "vault_license_secret_name" {
  type        = string
  description = "Name of Secrets Manager secret for Vault license."
  default     = "vault-license"
}

variable "vault_license_secret_value" {
  type        = string
  description = "Raw contents of the Vault license file to create as Secrets Manager secret."
  default     = null
  sensitive   = true
}

variable "vault_tls_secret_name" {
  type        = string
  description = "Name of Secrets Manager imported certificate secret for Vault TLS."
  default     = "vault-tls"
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

  validation {
    condition     = var.create_nomad_tls_self_signed ? var.nomad_region != null : true
    error_message = "`nomad_region` must be set when `create_nomad_tls_self_signed` is `true`."
  }
}

variable "nomad_fqdn" {
  type        = string
  description = "Fully qualified domain name (FQDN) of the Nomad environment."
  default     = null
}

#------------------------------------------------------------------------------
# Object Storage
#------------------------------------------------------------------------------
variable "create_snapshot_bucket" {
  type        = bool
  description = "Boolean to create an Object Storage bucket for snapshots."
  default     = false
}

variable "create_cos_instance" {
  type        = bool
  description = "Boolean to create an Object Storage instance for the snapshot bucket. Only valid when `create_snapshot_bucket` is `true`."
  default     = true
}

variable "cos_instance_id" {
  type        = string
  description = "CRN of existing Object Storage instance to create the snapshot bucket in when `create_cos_instance` is `false`. When `create_kms_key` is `true`, the instance must already be authorized to use the Key Protect instance."
  default     = null

  validation {
    condition     = var.cos_instance_id == null ? true : startswith(var.cos_instance_id, "crn:") && length(split(":", var.cos_instance_id)) == 10
    error_message = "`cos_instance_id` must be the CRN of an Object Storage instance."
  }

  validation {
    condition     = var.create_snapshot_bucket ? var.create_cos_instance != (var.cos_instance_id != null) : true
    error_message = "Set `cos_instance_id` when `create_cos_instance` is `false`, and leave it `null` when `create_cos_instance` is `true`."
  }
}

variable "create_vault_snapshot_hmac_key" {
  type        = bool
  description = "Boolean to create HMAC credentials with write access to the snapshot bucket and store them in the Vault secret group, for Vault automated snapshots. Only valid when `create_snapshot_bucket` is `true`."
  default     = false

  validation {
    condition     = var.create_vault_snapshot_hmac_key ? var.create_snapshot_bucket : true
    error_message = "`create_snapshot_bucket` must be `true` when `create_vault_snapshot_hmac_key` is `true`."
  }
}

variable "vault_snapshot_hmac_key_secret_name" {
  type        = string
  description = "Name of Secrets Manager secret for the HMAC credentials of Vault automated snapshots."
  default     = "vault-snapshot-hmac-key"
}

#------------------------------------------------------------------------------
# Cloud Logs
#------------------------------------------------------------------------------
variable "create_cloud_logs_instance" {
  type        = bool
  description = "Boolean to create a Cloud Logs instance to be used as a log forwarding destination."
  default     = false
}

variable "cloud_logs_instance_name" {
  type        = string
  description = "Name of Cloud Logs instance for log forwarding destination."
  default     = "logs"
}

variable "cloud_logs_retention_days" {
  type        = number
  description = "Number of days to retain logs within the Cloud Logs instance."
  default     = 30

  validation {
    condition     = contains([7, 14, 30, 60, 90], var.cloud_logs_retention_days)
    error_message = "Supported values are `7`, `14`, `30`, `60`, `90`."
  }
}
