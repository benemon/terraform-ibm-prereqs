# Copyright IBM Corp. 2026
# SPDX-License-Identifier: MPL-2.0

terraform {
  required_version = ">= 1.16"
  required_providers {
    ibm = {
      source  = "IBM-Cloud/ibm"
      version = ">= 2.12.0"
    }
  }
}

provider "ibm" {
  region = var.region
}

module "prereqs" {
  source = "../.."

  # --- Common --- #
  friendly_name_prefix = var.friendly_name_prefix
  common_tags          = var.common_tags
  region               = var.region
  resource_group_id    = var.resource_group_id

  # --- Networking --- #
  create_vpc                     = var.create_vpc
  vpc_address_prefix_cidrs       = var.vpc_address_prefix_cidrs
  subnet_cidrs                   = var.subnet_cidrs
  create_bastion                 = var.create_bastion
  vsi_host_distribution          = var.vsi_host_distribution
  bastion_cidr_allow_ingress_ssh = var.bastion_cidr_allow_ingress_ssh

  # --- SSH Key --- #
  create_ssh_key = var.create_ssh_key
  ssh_public_key = var.ssh_public_key

  # --- Key Protect --- #
  create_kms_key                  = var.create_kms_key
  kms_key_alias                   = var.kms_key_alias
  kms_key_rotation_interval_month = var.kms_key_rotation_interval_month

  # --- Secrets Manager Prereq Secrets --- #
  vault_license_secret_value        = var.vault_license_secret_value
  vault_tls_cert_pem                = var.vault_tls_cert_pem
  vault_tls_privkey_pem             = var.vault_tls_privkey_pem
  vault_tls_ca_bundle_pem           = var.vault_tls_ca_bundle_pem
  vault_tls_public_cert_common_name = var.vault_tls_public_cert_common_name

  # --- Key Protect Dedicated (Vault seal) --- #
  create_vault_seal_keystore          = var.create_vault_seal_keystore
  key_protect_dedicated_key_directory = var.key_protect_dedicated_key_directory

  # --- Object Storage --- #
  create_snapshot_bucket = var.create_snapshot_bucket

  oidc_client_secret_value                = var.oidc_client_secret_value
  create_dns_zone                         = var.create_dns_zone
  dns_zone_name                           = var.dns_zone_name
  create_cis_domain                       = var.create_cis_domain
  cis_domain_name                         = var.cis_domain_name
  cis_instance_crn                        = var.cis_instance_crn
  create_public_certificate_configuration = var.create_public_certificate_configuration
  lets_encrypt_private_key                = var.lets_encrypt_private_key
  lets_encrypt_environment                = var.lets_encrypt_environment

  # --- Secrets Manager Prereq Secrets --- #
  boundary_license_secret_value           = var.boundary_license_secret_value
  boundary_database_password_secret_value = var.boundary_database_password_secret_value
  boundary_tls_cert_pem                   = var.boundary_tls_cert_pem
  boundary_tls_privkey_pem                = var.boundary_tls_privkey_pem
  boundary_tls_ca_bundle_pem              = var.boundary_tls_ca_bundle_pem
  boundary_tls_public_cert_common_name    = var.boundary_tls_public_cert_common_name

  # --- Secrets Manager Prereq Secrets --- #
  tfe_license_secret_value             = var.tfe_license_secret_value
  tfe_encryption_password_secret_value = var.tfe_encryption_password_secret_value
  tfe_database_password_secret_value   = var.tfe_database_password_secret_value
  tfe_redis_password_secret_value      = var.tfe_redis_password_secret_value
  tfe_tls_cert_pem                     = var.tfe_tls_cert_pem
  tfe_tls_privkey_pem                  = var.tfe_tls_privkey_pem
  tfe_tls_ca_bundle_pem                = var.tfe_tls_ca_bundle_pem
  tfe_tls_public_cert_common_name      = var.tfe_tls_public_cert_common_name

  # --- Cloud Logs --- #
  create_cloud_logs_instance = var.create_cloud_logs_instance
  cloud_logs_retention_days  = var.cloud_logs_retention_days
}
