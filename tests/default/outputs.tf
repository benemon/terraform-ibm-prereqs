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

output "public_gateway_ids" {
  description = "Public gateway IDs."
  value       = module.prereqs.public_gateway_ids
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

output "bastion_security_group_id" {
  description = "Security group ID of bastion instance."
  value       = module.prereqs.bastion_security_group_id
}

output "ssh_key_id" {
  description = "ID of the VPC SSH key."
  value       = module.prereqs.ssh_key_id
}

output "ssh_key_fingerprint" {
  description = "Fingerprint of the VPC SSH key."
  value       = module.prereqs.ssh_key_fingerprint
}

output "key_protect_instance_guid" {
  description = "GUID of the Key Protect instance holding the root key."
  value       = module.prereqs.key_protect_instance_guid
}

output "kms_key_crn" {
  description = "CRN of the Key Protect root key."
  value       = module.prereqs.kms_key_crn
}

output "kms_key_id" {
  description = "ID of the Key Protect root key."
  value       = module.prereqs.kms_key_id
}

output "key_protect_dedicated_instance_guid" {
  description = "GUID of the Key Protect Dedicated instance holding the Vault seal keystore."
  value       = module.prereqs.key_protect_dedicated_instance_guid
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

output "secrets_manager_instance_guid" {
  description = "GUID of the Secrets Manager instance holding the secrets."
  value       = module.prereqs.secrets_manager_instance_guid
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

output "nomad_tls_secret_crn" {
  description = "CRN of Nomad TLS Secrets Manager imported certificate secret."
  value       = module.prereqs.nomad_tls_secret_crn
}

output "cos_instance_id" {
  description = "CRN of the Object Storage instance holding the snapshot bucket."
  value       = module.prereqs.cos_instance_id
}

output "snapshot_bucket_name" {
  description = "Name of the Object Storage bucket for snapshots."
  value       = module.prereqs.snapshot_bucket_name
}

output "snapshot_bucket_crn" {
  description = "CRN of the Object Storage bucket for snapshots."
  value       = module.prereqs.snapshot_bucket_crn
}

output "cloud_logs_instance_guid" {
  description = "GUID of the Cloud Logs instance."
  value       = module.prereqs.cloud_logs_instance_guid
}

output "cloud_logs_instance_crn" {
  description = "CRN of the Cloud Logs instance."
  value       = module.prereqs.cloud_logs_instance_crn
}

output "ssh_private_key_pem" {
  description = "Private key of the SSH key the test generates, for reaching the bastion."
  value       = tls_private_key.ssh.private_key_openssh
  sensitive   = true
}

output "private_instance_ip" {
  description = "Private IP of the instance with no floating IP."
  value       = ibm_is_instance.private.primary_network_interface[0].primary_ip[0].address
}
