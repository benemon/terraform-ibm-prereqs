# Copyright IBM Corp. 2026
# SPDX-License-Identifier: MPL-2.0

#------------------------------------------------------------------------------
# Versions
#------------------------------------------------------------------------------
terraform {
  required_version = ">= 1.16"
  required_providers {
    ibm = {
      source  = "IBM-Cloud/ibm"
      version = ">= 2.12.0"
    }
    random = {
      source  = "hashicorp/random"
      version = ">= 3.6.2"
    }
    tls = {
      source  = "hashicorp/tls"
      version = ">= 4.0.0"
    }
  }
}

#------------------------------------------------------------------------------
# Providers
#------------------------------------------------------------------------------
provider "ibm" {
  region = var.region
}

#------------------------------------------------------------------------------
# Test Fixtures
#------------------------------------------------------------------------------
resource "random_bytes" "suffix" {
  length = 4
}

locals {
  # random_bytes marks its output sensitive, which would make every name derived from it sensitive.
  suffix = nonsensitive(random_bytes.suffix.hex)
}

resource "tls_private_key" "ssh" {
  algorithm = "ED25519"
}

resource "tls_private_key" "tfe" {
  algorithm   = "ECDSA"
  ecdsa_curve = "P256"
}

resource "tls_self_signed_cert" "tfe" {
  private_key_pem       = tls_private_key.tfe.private_key_pem
  validity_period_hours = 24
  allowed_uses          = ["key_encipherment", "digital_signature", "server_auth"]
  dns_names             = ["tfe.example.com"]

  subject {
    common_name = "tfe.example.com"
  }
}

#------------------------------------------------------------------------------
# Module
#------------------------------------------------------------------------------
module "prereqs" {
  source = "../.."

  # --- Common --- #
  friendly_name_prefix = "ci-${local.suffix}"
  region               = var.region
  resource_group_id    = var.resource_group_id
  common_tags          = ["app:prereqs", "environment:sandbox", "scenario:default", "managedby:terraform"]

  # --- Networking --- #
  create_vpc                     = true
  vpc_address_prefix_cidrs       = ["10.0.0.0/20", "10.0.16.0/20", "10.0.32.0/20"]
  subnet_cidrs                   = ["10.0.1.0/24", "10.0.17.0/24", "10.0.33.0/24"]
  create_bastion                 = true
  bastion_image_id               = var.bastion_image_id
  bastion_cidr_allow_ingress_ssh = var.bastion_cidr_allow_ingress_ssh

  # --- SSH Key --- #
  create_ssh_key = true
  ssh_public_key = tls_private_key.ssh.public_key_openssh

  # --- Key Protect --- #
  create_kms_key                  = true
  kms_key_alias                   = "ci-${local.suffix}"
  kms_key_rotation_interval_month = 3

  # --- Secrets Manager Prereq Secrets --- #
  secrets_manager_plan                 = var.secrets_manager_plan
  tfe_license_secret_value             = "iamafaketfelicensekey"
  tfe_encryption_password_secret_value = "iamafaketfeencryptionpassword"
  tfe_database_password_secret_value   = "iamafaketfedatabasepassword"
  tfe_redis_password_secret_value      = "iamafaketferedispassword"
  # The module counts on whether a value is null; a template result is known to be non-null at plan time,
  # where a bare reference to a certificate generated in the same run is not.
  tfe_tls_cert_pem      = "${tls_self_signed_cert.tfe.cert_pem}\n"
  tfe_tls_privkey_pem   = tls_private_key.tfe.private_key_pem
  tfe_tls_ca_bundle_pem = tls_self_signed_cert.tfe.cert_pem

  # --- Nomad TLS --- #
  create_nomad_tls_self_signed = true
  nomad_region                 = "global"

  # --- Object Storage --- #
  create_snapshot_bucket = true

  # --- Cloud Logs --- #
  create_cloud_logs_instance = true

  # --- Key Protect Dedicated (Vault seal) --- #
  create_vault_seal_keystore          = var.create_vault_seal_keystore
  key_protect_dedicated_key_directory = var.key_protect_dedicated_key_directory
}
