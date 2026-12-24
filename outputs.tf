# Copyright IBM Corp. 2026
# SPDX-License-Identifier: MPL-2.0

#------------------------------------------------------------------------------
# Networking
#------------------------------------------------------------------------------
output "vpc_id" {
  description = "VPC ID."
  value       = local.vpc_id
}

output "subnet_ids" {
  description = "Subnet IDs, in the order of `subnet_cidrs`."
  value       = ibm_is_subnet.main[*].id
}

output "subnet_zones" {
  description = "Zones of the subnets, in the order of `subnet_cidrs`."
  value       = ibm_is_subnet.main[*].zone
}

output "public_gateway_addresses" {
  description = "Addresses that instances in the subnets reach the internet from, when this module creates the public gateways. A public load balancer admits them for the VPC's own instances to reach it."
  value       = ibm_is_public_gateway.main[*].floating_ip.address
}

output "public_gateway_ids" {
  description = "IDs of the public gateways the subnets are attached to, in zone order."
  value       = local.public_gateway_ids
}

output "bastion_public_ip" {
  description = "Floating IP of bastion instance."
  value       = try(ibm_is_floating_ip.bastion[0].address, null)
}

output "bastion_private_ip" {
  description = "Private IP of bastion instance."
  value       = try(ibm_is_instance.bastion[0].primary_network_interface[0].primary_ip[0].address, null)
}

output "vsi_image_id" {
  description = "Image ID resolved for the selected `vsi_host_distribution`."
  value       = local.vsi_image_id
}

output "bastion_security_group_id" {
  description = "Security group ID of bastion instance."
  value       = try(ibm_is_security_group.bastion[0].id, null)
}

output "product_security_group_ids" {
  description = "Map of the security groups created for the products to their IDs, keyed by role: `vault`, `vault-lb`, `boundary-controller`, `boundary-api-lb`, `boundary-ingress-worker`, `boundary-egress-worker`. Each product module adds its rules to its own."
  value       = { for role, group in ibm_is_security_group.product : role => group.id }
}

#------------------------------------------------------------------------------
# SSH Key
#------------------------------------------------------------------------------
output "ssh_key_id" {
  description = "ID of the VPC SSH key."
  value       = try(ibm_is_ssh_key.this[0].id, null)
}

output "ssh_key_fingerprint" {
  description = "Fingerprint of the VPC SSH key."
  value       = try(ibm_is_ssh_key.this[0].fingerprint, null)
}

#------------------------------------------------------------------------------
# Key Protect
#------------------------------------------------------------------------------
output "key_protect_instance_guid" {
  description = "GUID of the Key Protect instance holding the root key."
  value       = local.key_protect_instance_guid
}

output "kms_key_crn" {
  description = "CRN of the Key Protect root key."
  value       = local.kms_key_crn
}

output "kms_key_id" {
  description = "ID of the Key Protect root key."
  value       = try(ibm_kms_key.this[0].key_id, null)
}

#------------------------------------------------------------------------------
# Key Protect Dedicated (Vault seal)
#------------------------------------------------------------------------------
output "key_protect_dedicated_instance_guid" {
  description = "GUID of the Key Protect Dedicated instance holding the Vault seal keystore."
  value       = local.key_protect_dedicated_instance_guid
}

output "vault_seal_keystore_id" {
  description = "ID of the PKCS #11 keystore for the Vault seal."
  value       = try(jsondecode(data.local_command.vault_seal_keystore[0].stdout).id, null)
}

output "vault_seal_pkcs11_endpoint" {
  description = "Private PKCS #11 endpoint, as host and port, of the Key Protect Dedicated instance."
  value       = try("${local.key_protect_dedicated_endpoints["endpoints.private_p11"]}:50011", null)
}

output "vault_seal_pin_secret_crn" {
  description = "CRN of the Secrets Manager secret holding the PIN of the Vault seal keystore user."
  value       = try(ibm_sm_arbitrary_secret.vault_seal_pin[0].crn, null)
}

output "vault_seal_api_key_secret_crn" {
  description = "CRN of the Secrets Manager secret holding the API key of the Vault seal service ID."
  value       = try(ibm_sm_arbitrary_secret.vault_seal_api_key[0].crn, null)
}

#------------------------------------------------------------------------------
# Secrets Manager
#------------------------------------------------------------------------------
output "secrets_manager_instance_guid" {
  description = "GUID of the Secrets Manager instance holding the secrets."
  value       = local.secrets_exist ? local.secrets_manager_instance_guid : null
}

#------------------------------------------------------------------------------
# TFE Secrets Manager
#------------------------------------------------------------------------------
output "tfe_license_secret_crn" {
  description = "CRN of TFE license Secrets Manager secret."
  value       = try(ibm_sm_arbitrary_secret.tfe_license[0].crn, null)
}

output "tfe_encryption_password_secret_crn" {
  description = "CRN of TFE encryption password Secrets Manager secret."
  value       = try(ibm_sm_arbitrary_secret.tfe_encryption_password[0].crn, null)
}

output "tfe_database_password_secret_crn" {
  description = "CRN of TFE database password Secrets Manager secret."
  value       = try(ibm_sm_arbitrary_secret.tfe_database_password[0].crn, null)
}

output "tfe_database_user_password_secret_crn" {
  description = "CRN of TFE database user password Secrets Manager secret."
  value       = try(ibm_sm_arbitrary_secret.tfe_database_user_password[0].crn, null)
}

output "tfe_redis_password_secret_crn" {
  description = "CRN of TFE Redis password Secrets Manager secret."
  value       = try(ibm_sm_arbitrary_secret.tfe_redis_password[0].crn, null)
}

output "tfe_tls_secret_crn" {
  description = "CRN of TFE TLS Secrets Manager certificate secret."
  value       = try(ibm_sm_public_certificate.tfe_tls[0].crn, ibm_sm_imported_certificate.tfe_tls[0].crn, null)
}

#------------------------------------------------------------------------------
# Vault Secrets Manager
#------------------------------------------------------------------------------
output "vault_license_secret_crn" {
  description = "CRN of Vault license Secrets Manager secret."
  value       = try(ibm_sm_arbitrary_secret.vault_license[0].crn, null)
}

output "vault_tls_secret_crn" {
  description = "CRN of Vault TLS Secrets Manager certificate secret."
  value       = try(ibm_sm_public_certificate.vault_tls[0].crn, ibm_sm_imported_certificate.vault_tls[0].crn, null)
}

output "vault_secret_group_id" {
  description = "ID of the Secrets Manager secret group holding the Vault secrets."
  value       = try(ibm_sm_secret_group.vault[0].secret_group_id, null)
}

#------------------------------------------------------------------------------
# Boundary Secrets Manager
#------------------------------------------------------------------------------
output "boundary_license_secret_crn" {
  description = "CRN of Boundary license Secrets Manager secret."
  value       = try(ibm_sm_arbitrary_secret.boundary_license[0].crn, null)
}

output "boundary_database_password_secret_crn" {
  description = "CRN of Boundary database admin password Secrets Manager secret."
  value       = try(ibm_sm_arbitrary_secret.boundary_database_password[0].crn, null)
}

output "boundary_database_user_password_secret_crn" {
  description = "CRN of the Secrets Manager secret that holds the password of the database user the Boundary controllers connect as."
  value       = try(ibm_sm_arbitrary_secret.boundary_database_user_password[0].crn, null)
}

output "boundary_secret_group_id" {
  description = "ID of the Secrets Manager secret group that holds the Boundary secrets, for scoping the Boundary controllers' access."
  value       = try(ibm_sm_secret_group.boundary[0].secret_group_id, null)
}

output "boundary_worker_secret_group_id" {
  description = "ID of the Secrets Manager secret group for the Boundary workers' secrets: the controller module's `sm_boundary_worker_secret_group_id` and the worker module's `sm_worker_secret_group_id`."
  value       = try(ibm_sm_secret_group.boundary_worker[0].secret_group_id, null)
}

output "boundary_tls_secret_crn" {
  description = "CRN of Boundary TLS Secrets Manager certificate secret."
  value       = try(ibm_sm_public_certificate.boundary_tls[0].crn, ibm_sm_imported_certificate.boundary_tls[0].crn, null)
}

#------------------------------------------------------------------------------
# Nomad Secrets Manager
#------------------------------------------------------------------------------
output "nomad_license_secret_crn" {
  description = "CRN of Nomad license Secrets Manager secret."
  value       = try(ibm_sm_arbitrary_secret.nomad_license[0].crn, null)
}

output "nomad_gossip_encryption_key_secret_crn" {
  description = "CRN of Nomad gossip encryption key Secrets Manager secret."
  value       = try(ibm_sm_arbitrary_secret.nomad_gossip_encryption_key[0].crn, null)
}

output "nomad_tls_secret_crn" {
  description = "CRN of Nomad TLS Secrets Manager imported certificate secret."
  value       = try(ibm_sm_imported_certificate.nomad_tls[0].crn, null)
}

#------------------------------------------------------------------------------
# Consul Secrets Manager
#------------------------------------------------------------------------------
output "consul_license_secret_crn" {
  description = "CRN of Consul license Secrets Manager secret."
  value       = try(ibm_sm_arbitrary_secret.consul_license[0].crn, null)
}

output "consul_tls_secret_crn" {
  description = "CRN of Consul TLS Secrets Manager imported certificate secret."
  value       = try(ibm_sm_imported_certificate.consul_tls[0].crn, null)
}

#------------------------------------------------------------------------------
# Object Storage
#------------------------------------------------------------------------------
output "cos_instance_id" {
  description = "CRN of the Object Storage instance holding the snapshot bucket."
  value       = local.cos_instance_crn
}

output "snapshot_bucket_name" {
  description = "Name of the Object Storage bucket for snapshots."
  value       = try(ibm_cos_bucket.snapshot[0].bucket_name, null)
}

output "snapshot_bucket_crn" {
  description = "CRN of the Object Storage bucket for snapshots."
  value       = try(ibm_cos_bucket.snapshot[0].crn, null)
}

#------------------------------------------------------------------------------
# Cloud Logs
#------------------------------------------------------------------------------
output "cloud_logs_instance_guid" {
  description = "GUID of the Cloud Logs instance."
  value       = try(split(":", local.cloud_logs_instance_crn)[7], null)
}

output "cloud_logs_instance_crn" {
  description = "CRN of the Cloud Logs instance."
  value       = local.cloud_logs_instance_crn
}

#------------------------------------------------------------------------------
# OIDC
#------------------------------------------------------------------------------
output "oidc_secret_group_id" {
  description = "ID of the secret group holding the OIDC client secret."
  value       = try(ibm_sm_secret_group.oidc[0].secret_group_id, null)
}

output "oidc_client_secret_crn" {
  description = "CRN of the secret holding the OIDC client secret, for the bootstrap modules of Boundary and Vault."
  value       = try(ibm_sm_arbitrary_secret.oidc_client_secret[0].crn, null)
}

#------------------------------------------------------------------------------
# DNS Services
#------------------------------------------------------------------------------
output "dns_services_instance_guid" {
  description = "GUID of the DNS Services instance."
  value       = try(ibm_resource_instance.dns_services[0].guid, null)
}

output "dns_zone_id" {
  description = "ID of the private zone."
  value       = try(ibm_dns_zone.this[0].zone_id, null)
}

#------------------------------------------------------------------------------
# Cloud Internet Services
#------------------------------------------------------------------------------
output "cis_instance_crn" {
  description = "CRN of the Cloud Internet Services instance."
  value       = local.cis_instance_crn
}

output "cis_domain_id" {
  description = "ID of the Cloud Internet Services domain."
  value       = try(ibm_cis_domain.this[0].domain_id, null)
}

output "cis_name_servers" {
  description = "Name servers of the Cloud Internet Services domain, to set at the registrar or delegate to from the parent domain."
  value       = try(ibm_cis_domain.this[0].name_servers, null)
}
