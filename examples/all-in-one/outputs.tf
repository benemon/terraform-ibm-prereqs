# Copyright IBM Corp. 2026
# SPDX-License-Identifier: MPL-2.0

output "vpc_id" {
  description = "VPC ID."
  value       = module.prereqs.vpc_id
}

output "subnet_ids" {
  description = "Subnet IDs, in the order of `subnet_cidrs`."
  value       = module.prereqs.subnet_ids
}

output "subnet_zones" {
  description = "Zones of the subnets, in the order of `subnet_cidrs`."
  value       = module.prereqs.subnet_zones
}

output "vsi_image_id" {
  description = "Image ID resolved for the selected `vsi_host_distribution`."
  value       = module.prereqs.vsi_image_id
}

output "bastion_public_ip" {
  description = "Floating IP of bastion instance."
  value       = module.prereqs.bastion_public_ip
}

output "bastion_private_ip" {
  description = "Private IP of bastion instance."
  value       = module.prereqs.bastion_private_ip
}

output "ssh_key_id" {
  description = "ID of the VPC SSH key."
  value       = module.prereqs.ssh_key_id
}

output "kms_key_crn" {
  description = "CRN of the Key Protect root key."
  value       = module.prereqs.kms_key_crn
}

output "key_protect_instance_guid" {
  description = "GUID of the Key Protect instance holding the root key."
  value       = module.prereqs.key_protect_instance_guid
}

output "secrets_manager_instance_guid" {
  description = "GUID of the Secrets Manager instance holding the secrets."
  value       = module.prereqs.secrets_manager_instance_guid
}

output "vault_license_secret_crn" {
  description = "CRN of Vault license Secrets Manager secret."
  value       = module.prereqs.vault_license_secret_crn
}

output "vault_tls_secret_crn" {
  description = "CRN of Vault TLS Secrets Manager imported certificate secret."
  value       = module.prereqs.vault_tls_secret_crn
}

output "vault_seal_keystore_id" {
  description = "ID of the PKCS #11 keystore for the Vault seal."
  value       = module.prereqs.vault_seal_keystore_id
}

output "vault_seal_pkcs11_endpoint" {
  description = "Private PKCS #11 endpoint, as host and port, of the Key Protect Dedicated instance."
  value       = module.prereqs.vault_seal_pkcs11_endpoint
}

output "vault_seal_pin_secret_crn" {
  description = "CRN of the Secrets Manager secret holding the PIN of the Vault seal keystore user."
  value       = module.prereqs.vault_seal_pin_secret_crn
}

output "vault_seal_api_key_secret_crn" {
  description = "CRN of the Secrets Manager secret holding the API key of the Vault seal service ID."
  value       = module.prereqs.vault_seal_api_key_secret_crn
}

output "snapshot_bucket_name" {
  description = "Name of the Object Storage bucket for snapshots."
  value       = module.prereqs.snapshot_bucket_name
}

output "snapshot_bucket_crn" {
  description = "CRN of the Object Storage bucket for snapshots."
  value       = module.prereqs.snapshot_bucket_crn
}

output "cos_instance_id" {
  description = "CRN of the Object Storage instance holding the snapshot bucket."
  value       = module.prereqs.cos_instance_id
}

output "vault_secret_group_id" {
  description = "ID of the Secrets Manager secret group holding the Vault secrets."
  value       = module.prereqs.vault_secret_group_id
}

output "cis_instance_crn" {
  description = "CRN of the Cloud Internet Services instance."
  value       = module.prereqs.cis_instance_crn
}

output "cis_domain_id" {
  description = "ID of the Cloud Internet Services domain."
  value       = module.prereqs.cis_domain_id
}

output "cis_name_servers" {
  description = "Name servers of the Cloud Internet Services domain, to set at the registrar or delegate to from the parent domain."
  value       = module.prereqs.cis_name_servers
}

output "boundary_license_secret_crn" {
  description = "CRN of Boundary license Secrets Manager secret."
  value       = module.prereqs.boundary_license_secret_crn
}

output "boundary_database_password_secret_crn" {
  description = "CRN of Boundary database admin password Secrets Manager secret."
  value       = module.prereqs.boundary_database_password_secret_crn
}

output "boundary_database_user_password_secret_crn" {
  description = "CRN of the Secrets Manager secret that holds the password of the database user the Boundary controllers connect as."
  value       = module.prereqs.boundary_database_user_password_secret_crn
}

output "boundary_worker_secret_group_id" {
  description = "ID of the Secrets Manager secret group for the Boundary workers' secrets."
  value       = module.prereqs.boundary_worker_secret_group_id
}

output "product_security_group_ids" {
  description = "Map of the security groups created for the products to their IDs, keyed by role."
  value       = module.prereqs.product_security_group_ids
}

output "boundary_tls_secret_crn" {
  description = "CRN of Boundary TLS Secrets Manager imported certificate secret."
  value       = module.prereqs.boundary_tls_secret_crn
}

output "tfe_license_secret_crn" {
  description = "CRN of TFE license Secrets Manager secret."
  value       = module.prereqs.tfe_license_secret_crn
}

output "tfe_encryption_password_secret_crn" {
  description = "CRN of TFE encryption password Secrets Manager secret."
  value       = module.prereqs.tfe_encryption_password_secret_crn
}

output "tfe_database_password_secret_crn" {
  description = "CRN of TFE database password Secrets Manager secret."
  value       = module.prereqs.tfe_database_password_secret_crn
}

output "tfe_redis_password_secret_crn" {
  description = "CRN of TFE Redis password Secrets Manager secret."
  value       = module.prereqs.tfe_redis_password_secret_crn
}

output "tfe_tls_secret_crn" {
  description = "CRN of TFE TLS Secrets Manager imported certificate secret."
  value       = module.prereqs.tfe_tls_secret_crn
}

output "cloud_logs_instance_guid" {
  description = "GUID of the Cloud Logs instance."
  value       = module.prereqs.cloud_logs_instance_guid
}

output "cloud_logs_instance_crn" {
  description = "CRN of the Cloud Logs instance."
  value       = module.prereqs.cloud_logs_instance_crn
}

output "boundary_secret_group_id" {
  description = "ID of the Secrets Manager secret group that holds the Boundary secrets, for scoping the Boundary controllers' access."
  value       = module.prereqs.boundary_secret_group_id
}

output "oidc_client_secret_crn" {
  description = "CRN of the secret holding the OIDC client secret, for the bootstrap modules of Boundary and Vault."
  value       = module.prereqs.oidc_client_secret_crn
}
