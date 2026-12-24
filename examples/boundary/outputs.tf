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

output "boundary_secret_group_id" {
  description = "ID of the Secrets Manager secret group that holds the Boundary secrets, for scoping the Boundary controllers' access."
  value       = module.prereqs.boundary_secret_group_id
}

output "oidc_client_secret_crn" {
  description = "CRN of the secret holding the OIDC client secret, for the bootstrap modules of Boundary and Vault."
  value       = module.prereqs.oidc_client_secret_crn
}
