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

#------------------------------------------------------------------------------
# Cloud Internet Services and public certificates
#------------------------------------------------------------------------------
variable "oidc_client_secret_value" {
  type        = string
  description = "Client secret registered with the OIDC identity provider that Boundary and Vault sign users in through."
  default     = null
  sensitive   = true
}

variable "create_dns_zone" {
  type        = bool
  description = "Boolean to create a DNS Services instance and a private zone for the private names of the products, resolvable only in the VPC."
  default     = false
}

variable "dns_zone_name" {
  type        = string
  description = "Name of the private zone to create. Required if `create_dns_zone` is `true`."
  default     = null
}

variable "create_cis_domain" {
  type        = bool
  description = "Boolean to create a Cloud Internet Services domain for the public names of the products. The domain is pending until its name servers, in the `cis_name_servers` output, are set at the registrar or delegated from the parent domain."
  default     = false
}

variable "cis_domain_name" {
  type        = string
  description = "Name of the Cloud Internet Services domain to create, a registered domain or a subdomain delegated to it. Required if `create_cis_domain` is `true`."
  default     = null

  validation {
    condition     = var.create_cis_domain ? var.cis_domain_name != null : true
    error_message = "Value must be set when `create_cis_domain` is `true`."
  }
}

variable "cis_instance_crn" {
  type        = string
  description = "CRN of existing Cloud Internet Services instance, for the domain and for validating public certificates. When `null`, an instance is created when `create_cis_domain` is `true`. The name servers of a domain belong to its instance."
  default     = null
}

variable "create_public_certificate_configuration" {
  type        = bool
  description = "Boolean to configure the Secrets Manager instance to order public certificates from Let's Encrypt, validated through Cloud Internet Services. Configure each Secrets Manager instance once."
  default     = false

  validation {
    condition     = var.create_public_certificate_configuration ? (var.create_cis_domain || var.cis_instance_crn != null) : true
    error_message = "Either `create_cis_domain` must be `true` or `cis_instance_crn` must be set when `create_public_certificate_configuration` is `true`."
  }
}

variable "lets_encrypt_private_key" {
  type        = string
  description = "Private key of a registered Let's Encrypt account, in PEM format. Required if `create_public_certificate_configuration` is `true`."
  default     = null
  sensitive   = true

  validation {
    condition     = var.create_public_certificate_configuration ? nonsensitive(var.lets_encrypt_private_key != null) : true
    error_message = "Value must be set when `create_public_certificate_configuration` is `true`."
  }
}

variable "lets_encrypt_environment" {
  type        = string
  description = "Let's Encrypt environment the account in `lets_encrypt_private_key` is registered in. Certificates from `staging` are not trusted."
  default     = "production"

  validation {
    condition     = contains(["production", "staging"], var.lets_encrypt_environment)
    error_message = "Value must be `production` or `staging`."
  }
}

variable "vault_tls_public_cert_common_name" {
  type        = string
  description = "Fully qualified domain name to order a Vault TLS certificate for from a public certificate authority, in place of `vault_tls_cert_pem`. The name must be in the Cloud Internet Services domain, and the Secrets Manager instance must be configured for public certificates."
  default     = null

  validation {
    condition     = var.vault_tls_public_cert_common_name != null ? nonsensitive(var.vault_tls_cert_pem == null) : true
    error_message = "Set either `vault_tls_cert_pem` or `vault_tls_public_cert_common_name`, not both."
  }
}

#------------------------------------------------------------------------------
# Secrets Manager Prereq Secrets
#------------------------------------------------------------------------------
variable "boundary_license_secret_value" {
  type        = string
  description = "Raw contents of the Boundary license file to create as Secrets Manager secret."
  default     = null
  sensitive   = true
}

variable "boundary_database_password_secret_value" {
  type        = string
  description = "Value of Boundary database admin password to create as Secrets Manager secret. When `null`, a password is generated with the other Boundary secrets."
  default     = null
  sensitive   = true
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

variable "boundary_tls_public_cert_common_name" {
  type        = string
  description = "Fully qualified domain name to order a Boundary TLS certificate for from a public certificate authority, in place of `boundary_tls_cert_pem`. The name must be in the Cloud Internet Services domain, and the Secrets Manager instance must be configured for public certificates."
  default     = null

  validation {
    condition     = var.boundary_tls_public_cert_common_name != null ? nonsensitive(var.boundary_tls_cert_pem == null) : true
    error_message = "Set either `boundary_tls_cert_pem` or `boundary_tls_public_cert_common_name`, not both."
  }
}

#------------------------------------------------------------------------------
# Secrets Manager Prereq Secrets
#------------------------------------------------------------------------------
variable "tfe_license_secret_value" {
  type        = string
  description = "Raw contents of the TFE license file to create as Secrets Manager secret."
  default     = null
  sensitive   = true
}

variable "tfe_encryption_password_secret_value" {
  type        = string
  description = "Value of TFE encryption password to create as Secrets Manager secret."
  default     = null
  sensitive   = true
}

variable "tfe_database_password_secret_value" {
  type        = string
  description = "Value of TFE database password to create as Secrets Manager secret."
  default     = null
  sensitive   = true
}

variable "tfe_redis_password_secret_value" {
  type        = string
  description = "Value of TFE Redis password to create as Secrets Manager secret."
  default     = null
  sensitive   = true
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
# Cloud Logs
#------------------------------------------------------------------------------
variable "create_cloud_logs_instance" {
  type        = bool
  description = "Boolean to create a Cloud Logs instance to be used as a log forwarding destination."
  default     = false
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

variable "tfe_tls_public_cert_common_name" {
  type        = string
  description = "Fully qualified domain name to order a TFE TLS certificate for from a public certificate authority, in place of `tfe_tls_cert_pem`. The name must be in the Cloud Internet Services domain, and the Secrets Manager instance must be configured for public certificates."
  default     = null

  validation {
    condition     = var.tfe_tls_public_cert_common_name != null ? nonsensitive(var.tfe_tls_cert_pem == null) : true
    error_message = "Set either `tfe_tls_cert_pem` or `tfe_tls_public_cert_common_name`, not both."
  }
}
