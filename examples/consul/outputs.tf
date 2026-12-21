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

output "consul_license_secret_crn" {
  description = "CRN of Consul license Secrets Manager secret."
  value       = module.prereqs.consul_license_secret_crn
}

output "consul_tls_secret_crn" {
  description = "CRN of Consul TLS Secrets Manager imported certificate secret."
  value       = module.prereqs.consul_tls_secret_crn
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
