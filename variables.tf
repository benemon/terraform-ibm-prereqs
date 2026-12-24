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

variable "tfvars_output_directory" {
  type        = string
  description = "Path of an existing directory to write one `<product>.auto.tfvars` file a product into, holding the inputs of that product's module that this module creates. When `null`, no file is written."
  default     = null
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
  description = "ID of existing VPC to create the subnets, public gateways and bastion in when `create_vpc` is `false`. Its address prefixes and existing subnets are left as they are."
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
  description = "List of subnet CIDR ranges to create in VPC. Subnets are placed in zones in order, and each must be within the address prefix of its zone. In an existing VPC, each must also be clear of its existing subnets."
  default     = []
}

variable "create_public_gateways" {
  type        = bool
  description = "Boolean to create a public gateway in each zone that has a subnet and attach it to the subnets of that zone, for outbound internet access. A VPC has one public gateway a zone: in an existing VPC, no zone used may already have one."
  default     = true
}

variable "public_gateway_ids" {
  type        = list(string)
  description = "List of existing public gateway IDs to attach the subnets to, one for every zone that has a subnet, in zone order. When set, no public gateway is created."
  default     = []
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
  default     = "nxf-2x1"
}

variable "bastion_subnet_id" {
  type        = string
  description = "ID of subnet to create the bastion instance in. Defaults to the first subnet this module creates."
  default     = null

  validation {
    condition     = var.create_bastion && !var.create_vpc ? var.bastion_subnet_id != null || length(var.subnet_cidrs) > 0 : true
    error_message = "`bastion_subnet_id` or `subnet_cidrs` must be set when `create_bastion` is `true` and `create_vpc` is `false`."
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

variable "key_protect_instance_guid" {
  type        = string
  description = "GUID of existing Key Protect instance to create the root key in. When `null`, a Key Protect instance is created, unless `create_vault_seal_keystore` is `true`: the root key is then created in the Key Protect Dedicated instance. An existing instance must already be authorized for VPC block storage."
  default     = null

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

variable "kms_authorize_databases" {
  type        = bool
  description = "Boolean to authorize Databases for PostgreSQL deployments in the resource group to use the Key Protect instance this module creates, so that a product's database can be encrypted with the root key. An existing instance must already be authorized."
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

variable "key_protect_dedicated_instance_guid" {
  type        = string
  description = "GUID of existing, initialised Key Protect Dedicated instance to create the Vault seal keystore in. When `null`, a Key Protect Dedicated instance is created. For an existing instance, `key_protect_dedicated_key_directory` must hold the key files written when that instance was created."
  default     = null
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
variable "secrets_manager_instance_guid" {
  type        = string
  description = "GUID of existing Secrets Manager instance to create secrets in. Must be in `region`. When `null`, a Secrets Manager instance is created when any secret value is set."
  default     = null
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

  validation {
    condition = var.tfe_database_password_secret_value == null ? true : (
      can(regex("^[A-Za-z0-9][A-Za-z0-9_-]{14,31}$", var.tfe_database_password_secret_value)) &&
      can(regex("[0-9]", var.tfe_database_password_secret_value)) &&
      can(regex("[A-Z]", var.tfe_database_password_secret_value)) &&
      can(regex("[a-z]", var.tfe_database_password_secret_value))
    )
    error_message = "Password must be 15 to 32 characters, begin with a letter or number, contain upper and lower case letters and a number, and use no special characters other than `-` and `_`."
  }
}

variable "tfe_database_user_password_secret_name" {
  type        = string
  description = "Name of Secrets Manager secret for TFE database user password."
  default     = "tfe-database-user-password"
}

variable "tfe_database_user_password_secret_value" {
  type        = string
  description = "Value of TFE database user password to create as Secrets Manager secret."
  default     = null
  sensitive   = true

  validation {
    condition = var.tfe_database_user_password_secret_value == null ? true : (
      can(regex("^[A-Za-z0-9][A-Za-z0-9_-]{14,31}$", var.tfe_database_user_password_secret_value)) &&
      can(regex("[0-9]", var.tfe_database_user_password_secret_value)) &&
      can(regex("[A-Z]", var.tfe_database_user_password_secret_value)) &&
      can(regex("[a-z]", var.tfe_database_user_password_secret_value))
    )
    error_message = "Password must be 15 to 32 characters, begin with a letter or number, contain upper and lower case letters and a number, and use no special characters other than `-` and `_`."
  }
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

variable "tfe_tls_public_cert_common_name" {
  type        = string
  description = "Fully qualified domain name to order a TFE TLS certificate for from a public certificate authority, in place of `tfe_tls_cert_pem`. The name must be in the Cloud Internet Services domain, and the Secrets Manager instance must be configured for public certificates."
  default     = null

  validation {
    condition     = var.tfe_tls_public_cert_common_name != null ? nonsensitive(var.tfe_tls_cert_pem == null) : true
    error_message = "Set either `tfe_tls_cert_pem` or `tfe_tls_public_cert_common_name`, not both."
  }
}

variable "tfe_tls_privkey_pem" {
  type        = string
  description = "TFE TLS private key in PEM format, stored with the TFE TLS certificate."
  default     = null
  sensitive   = true

  validation {
    condition     = var.tfe_tls_cert_pem == null || var.tfe_tls_privkey_pem != null
    error_message = "Set `tfe_tls_privkey_pem` with an imported TFE TLS certificate."
  }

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
  description = "Name of Secrets Manager secret for Boundary database admin password."
  default     = "boundary-database-password"
}

variable "boundary_database_password_secret_value" {
  type        = string
  description = "Value of Boundary database admin password to create as Secrets Manager secret. When `null`, a password is generated with the other Boundary secrets."
  default     = null
  sensitive   = true

  validation {
    condition = var.boundary_database_password_secret_value == null ? true : (
      can(regex("^[A-Za-z0-9][A-Za-z0-9_-]{14,31}$", var.boundary_database_password_secret_value)) &&
      can(regex("[0-9]", var.boundary_database_password_secret_value)) &&
      can(regex("[A-Z]", var.boundary_database_password_secret_value)) &&
      can(regex("[a-z]", var.boundary_database_password_secret_value))
    )
    error_message = "A Databases for PostgreSQL password is 15 to 32 characters of letters, numbers, `-` and `_`, begins with a letter or number, and has an upper case letter, a lower case letter and a number."
  }
}

variable "boundary_database_user_password_secret_name" {
  type        = string
  description = "Name of Secrets Manager secret for the generated password of the database user the Boundary controllers connect as."
  default     = "boundary-database-user-password"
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

variable "boundary_tls_public_cert_common_name" {
  type        = string
  description = "Fully qualified domain name to order a Boundary TLS certificate for from a public certificate authority, in place of `boundary_tls_cert_pem`. The name must be in the Cloud Internet Services domain, and the Secrets Manager instance must be configured for public certificates."
  default     = null

  validation {
    condition     = var.boundary_tls_public_cert_common_name != null ? nonsensitive(var.boundary_tls_cert_pem == null) : true
    error_message = "Set either `boundary_tls_cert_pem` or `boundary_tls_public_cert_common_name`, not both."
  }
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

variable "vault_tls_public_cert_common_name" {
  type        = string
  description = "Fully qualified domain name to order a Vault TLS certificate for from a public certificate authority, in place of `vault_tls_cert_pem`. The name must be in the Cloud Internet Services domain, and the Secrets Manager instance must be configured for public certificates."
  default     = null

  validation {
    condition     = var.vault_tls_public_cert_common_name != null ? nonsensitive(var.vault_tls_cert_pem == null) : true
    error_message = "Set either `vault_tls_cert_pem` or `vault_tls_public_cert_common_name`, not both."
  }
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

variable "cos_instance_id" {
  type        = string
  description = "CRN of existing Object Storage instance to create the snapshot bucket in. When `null`, an Object Storage instance is created. When `create_kms_key` is `true`, an existing instance must already be authorized to use the Key Protect instance."
  default     = null

  validation {
    condition     = var.cos_instance_id == null ? true : startswith(var.cos_instance_id, "crn:") && length(split(":", var.cos_instance_id)) == 10
    error_message = "`cos_instance_id` must be the CRN of an Object Storage instance."
  }
}

#------------------------------------------------------------------------------
# Cloud Logs
#------------------------------------------------------------------------------
variable "create_cloud_logs_instance" {
  type        = bool
  description = "Boolean to create a Cloud Logs instance to be used as a log forwarding destination."
  default     = false
}

variable "cloud_logs_instance_crn" {
  type        = string
  description = "CRN of existing IBM Cloud Logs instance for the products to send their logs to. Used when `create_cloud_logs_instance` is `false`."
  default     = null

  validation {
    condition     = var.cloud_logs_instance_crn == null ? true : can(regex("^crn:v1:[a-z0-9-]+:[a-z0-9-]+:logs:[a-z0-9-]+:a/[0-9a-f]+:[0-9a-f-]+::$", var.cloud_logs_instance_crn))
    error_message = "Value must be the CRN of an IBM Cloud Logs instance."
  }

  validation {
    condition     = !(var.create_cloud_logs_instance && var.cloud_logs_instance_crn != null)
    error_message = "`cloud_logs_instance_crn` must be `null` when `create_cloud_logs_instance` is `true`."
  }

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

#------------------------------------------------------------------------------
# OIDC
#------------------------------------------------------------------------------
variable "oidc_client_secret_value" {
  type        = string
  description = "Client secret registered with the OIDC identity provider that Boundary and Vault sign users in through. Stored in a secret group no instance reads; its CRN is the `oidc_client_secret_crn` output. When `null`, nothing is created."
  default     = null
  sensitive   = true
}

#------------------------------------------------------------------------------
# DNS Services
#------------------------------------------------------------------------------
variable "create_dns_zone" {
  type        = bool
  description = "Boolean to create a DNS Services instance and a private zone for the private names of the products, resolvable only in the VPC. A private zone hides a public domain of the same name from the VPC: a name that must resolve there, such as a public Boundary name, needs a record in the private zone too."
  default     = false
}

variable "dns_zone_name" {
  type        = string
  description = "Name of the private zone to create. Required if `create_dns_zone` is `true`."
  default     = null

  validation {
    condition     = var.create_dns_zone ? var.dns_zone_name != null : true
    error_message = "Value must be set when `create_dns_zone` is `true`."
  }
}

#------------------------------------------------------------------------------
# Cloud Internet Services and public certificates
#------------------------------------------------------------------------------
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

variable "cis_plan" {
  type        = string
  description = "Plan of the Cloud Internet Services instance."
  default     = "standard-next"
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
  description = "Let's Encrypt environment the account in `lets_encrypt_private_key` is registered in. Certificates from `staging` are not trusted by clients, or by a product's nodes of each other: use it to test issuance, not to run a stack."
  default     = "production"

  validation {
    condition     = contains(["production", "staging"], var.lets_encrypt_environment)
    error_message = "Value must be `production` or `staging`."
  }
}

variable "public_certificate_ca_configuration_name" {
  type        = string
  description = "Name of the Secrets Manager certificate authority configuration that public certificates are ordered with. Created when `create_public_certificate_configuration` is `true`; otherwise it must exist in the Secrets Manager instance."
  default     = "lets-encrypt"
}

variable "public_certificate_dns_configuration_name" {
  type        = string
  description = "Name of the Secrets Manager DNS provider configuration that public certificates are validated with. Created when `create_public_certificate_configuration` is `true`; otherwise it must exist in the Secrets Manager instance."
  default     = "cloud-internet-services"
}
