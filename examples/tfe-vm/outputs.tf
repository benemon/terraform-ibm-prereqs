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

output "tfe_database_user_password_secret_crn" {
  description = "CRN of TFE database user password Secrets Manager secret."
  value       = module.prereqs.tfe_database_user_password_secret_crn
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
