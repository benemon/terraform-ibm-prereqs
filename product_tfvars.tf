# Copyright IBM Corp. 2026
# SPDX-License-Identifier: MPL-2.0

#------------------------------------------------------------------------------
# Inputs for the product modules, as tfvars files
#------------------------------------------------------------------------------
locals {
  # With two subnets a zone, the first of each zone hold the nodes and the second the load balancers.
  tfvars_zone_count        = length(distinct(ibm_is_subnet.main[*].zone))
  tfvars_split_subnets     = local.tfvars_zone_count > 0 && length(ibm_is_subnet.main) >= 2 * local.tfvars_zone_count
  tfvars_node_subnet_ids   = local.tfvars_split_subnets ? slice(ibm_is_subnet.main[*].id, 0, local.tfvars_zone_count) : null
  tfvars_lb_subnet_ids     = local.tfvars_split_subnets ? slice(ibm_is_subnet.main[*].id, local.tfvars_zone_count, 2 * local.tfvars_zone_count) : null
  tfvars_ssh_key_ids       = var.create_ssh_key ? [ibm_is_ssh_key.this[0].id] : null
  tfvars_bastion_sg_ids    = var.create_bastion ? [ibm_is_security_group.bastion[0].id] : null
  tfvars_cloud_logs_crn    = local.cloud_logs_instance_crn
  tfvars_cis_domain_id     = try(ibm_cis_domain.this[0].domain_id, null)
  tfvars_dns_instance_guid = try(ibm_resource_instance.dns_services[0].guid, null)
  tfvars_dns_zone_id       = try(ibm_dns_zone.this[0].zone_id, null)
  tfvars_sg                = { for role, group in ibm_is_security_group.product : role => group.id }
  tfvars_bastion_sg        = var.create_bastion ? [ibm_is_security_group.bastion[0].id] : []
  # Vault is reached by the bastion, by Boundary's egress workers, by Terraform Enterprise's runs, which
  # configure it, and by Boundary's controllers, which read the keys that sign Vault's identity tokens.
  tfvars_vault_lb_client_ids = concat(local.tfvars_bastion_sg, [for role in ["boundary-egress-worker", "tfe", "boundary-controller"] : local.tfvars_sg[role] if contains(keys(local.tfvars_sg), role)])
  tfvars_vault_lb_clients    = length(local.tfvars_vault_lb_client_ids) > 0 ? local.tfvars_vault_lb_client_ids : null
  # Terraform Enterprise is reached by the bastion, by Boundary's egress workers, and by Vault and Boundary's
  # controllers, which read the keys that sign its runs' identity tokens.
  tfvars_tfe_lb_client_ids = concat(local.tfvars_bastion_sg, [for role in ["boundary-egress-worker", "vault", "boundary-controller"] : local.tfvars_sg[role] if contains(keys(local.tfvars_sg), role)])
  tfvars_tfe_lb_clients    = length(local.tfvars_tfe_lb_client_ids) > 0 ? local.tfvars_tfe_lb_client_ids : null

  # Each map is keyed by the product module's own input names.
  product_tfvars = {
    "vault" = local.vault_secrets_exist ? {
      resource_group_id                  = var.resource_group_id
      net_vpc_id                         = local.vpc_id
      net_vault_subnet_ids               = local.tfvars_node_subnet_ids
      net_lb_subnet_ids                  = local.tfvars_lb_subnet_ids
      net_vault_security_group_id        = try(local.tfvars_sg["vault"], null)
      net_lb_security_group_id           = try(local.tfvars_sg["vault-lb"], null)
      net_ingress_ssh_security_group_ids = local.tfvars_bastion_sg_ids
      net_ingress_lb_security_group_ids  = local.tfvars_vault_lb_clients
      sm_vault_license_crn               = try(ibm_sm_arbitrary_secret.vault_license[0].crn, null)
      sm_vault_tls_crn                   = try(ibm_sm_public_certificate.vault_tls[0].crn, ibm_sm_imported_certificate.vault_tls[0].crn, null)
      sm_vault_secret_group_id           = try(ibm_sm_secret_group.vault[0].secret_group_id, null)
      vault_seal_pkcs11_keystore_id      = try(jsondecode(data.local_command.vault_seal_keystore[0].stdout).id, null)
      vault_seal_pkcs11_endpoint         = try("${local.key_protect_dedicated_endpoints["endpoints.private_p11"]}:50011", null)
      sm_vault_seal_pin_crn              = try(ibm_sm_arbitrary_secret.vault_seal_pin[0].crn, null)
      sm_vault_seal_api_key_crn          = try(ibm_sm_arbitrary_secret.vault_seal_api_key[0].crn, null)
      vm_ssh_key_ids                     = local.tfvars_ssh_key_ids
      vm_volume_encryption_key_crn       = local.kms_key_crn
      cloud_logs_instance_crn            = local.tfvars_cloud_logs_crn
      cos_instance_crn                   = local.cos_instance_crn
      snapshot_bucket_name               = try(ibm_cos_bucket.snapshot[0].bucket_name, null)
      cis_instance_crn                   = local.cis_instance_crn
      cis_domain_id                      = local.tfvars_cis_domain_id
      dns_services_instance_guid         = local.tfvars_dns_instance_guid
      dns_zone_id                        = local.tfvars_dns_zone_id
    } : null
    "boundary-controller" = local.boundary_secrets_exist ? {
      resource_group_id                      = var.resource_group_id
      vpc_id                                 = local.vpc_id
      controller_subnet_ids                  = local.tfvars_node_subnet_ids
      api_lb_subnet_ids                      = local.tfvars_lb_subnet_ids
      controller_security_group_id           = try(local.tfvars_sg["boundary-controller"], null)
      api_lb_security_group_id               = try(local.tfvars_sg["boundary-api-lb"], null)
      sg_allow_ingress_vm_ssh                = local.tfvars_bastion_sg_ids
      sg_allow_ingress_boundary_443          = local.tfvars_bastion_sg_ids
      sg_allow_ingress_boundary_9201         = try([local.tfvars_sg["boundary-ingress-worker"]], null)
      sm_boundary_license_crn                = try(ibm_sm_arbitrary_secret.boundary_license[0].crn, null)
      sm_boundary_tls_crn                    = try(ibm_sm_public_certificate.boundary_tls[0].crn, ibm_sm_imported_certificate.boundary_tls[0].crn, null)
      sm_boundary_database_password_crn      = try(ibm_sm_arbitrary_secret.boundary_database_password[0].crn, null)
      sm_boundary_database_user_password_crn = try(ibm_sm_arbitrary_secret.boundary_database_user_password[0].crn, null)
      sm_boundary_secret_group_id            = try(ibm_sm_secret_group.boundary[0].secret_group_id, null)
      sm_boundary_worker_secret_group_id     = try(ibm_sm_secret_group.boundary_worker[0].secret_group_id, null)
      key_protect_instance_guid              = local.key_protect_instance_guid
      vm_ssh_key_ids                         = local.tfvars_ssh_key_ids
      vm_volume_encryption_key_crn           = local.kms_key_crn
      database_kms_key_crn                   = local.kms_key_crn
      cloud_logs_instance_crn                = local.tfvars_cloud_logs_crn
      cos_instance_crn                       = local.cos_instance_crn
      cis_instance_crn                       = local.cis_instance_crn
      cis_domain_id                          = local.tfvars_cis_domain_id
      dns_services_instance_guid             = local.tfvars_dns_instance_guid
      dns_zone_id                            = local.tfvars_dns_zone_id
    } : null
    "tfe" = local.tfe_secrets_exist ? {
      region                             = var.region
      resource_group_id                  = var.resource_group_id
      resource_tags                      = var.common_tags
      vpc_id                             = local.vpc_id
      tfe_subnet_ids                     = local.tfvars_node_subnet_ids
      lb_subnet_ids                      = local.tfvars_lb_subnet_ids
      tfe_security_group_id              = try(local.tfvars_sg["tfe"], null)
      lb_security_group_id               = try(local.tfvars_sg["tfe-lb"], null)
      sg_allow_ingress_vm_ssh            = local.tfvars_bastion_sg_ids
      sg_allow_ingress_tfe_443           = local.tfvars_tfe_lb_clients
      sm_tfe_license_crn                 = try(ibm_sm_arbitrary_secret.tfe_license[0].crn, null)
      sm_tfe_encryption_password_crn     = try(ibm_sm_arbitrary_secret.tfe_encryption_password[0].crn, null)
      sm_tfe_database_admin_password_crn = try(ibm_sm_arbitrary_secret.tfe_database_password[0].crn, null)
      sm_tfe_database_user_password_crn  = try(ibm_sm_arbitrary_secret.tfe_database_user_password[0].crn, null)
      sm_tfe_redis_password_crn          = try(ibm_sm_arbitrary_secret.tfe_redis_password[0].crn, null)
      sm_tfe_tls_crn                     = try(ibm_sm_public_certificate.tfe_tls[0].crn, ibm_sm_imported_certificate.tfe_tls[0].crn, null)
      sm_tfe_secret_group_id             = try(ibm_sm_secret_group.tfe[0].secret_group_id, null)
      key_protect_instance_guid          = local.key_protect_instance_guid
      vm_ssh_key_ids                     = local.tfvars_ssh_key_ids
      vm_volume_encryption_key_crn       = local.kms_key_crn
      cloud_logs_instance_crn            = local.tfvars_cloud_logs_crn
      cos_instance_crn                   = local.cos_instance_crn
      cis_instance_crn                   = local.cis_instance_crn
      cis_domain_id                      = local.tfvars_cis_domain_id
      dns_services_instance_guid         = local.tfvars_dns_instance_guid
      dns_zone_id                        = local.tfvars_dns_zone_id
    } : null
    "boundary-ingress-worker" = local.boundary_secrets_exist ? {
      resource_group_id              = var.resource_group_id
      vpc_id                         = local.vpc_id
      worker_subnet_ids              = local.tfvars_node_subnet_ids
      worker_security_group_id       = try(local.tfvars_sg["boundary-ingress-worker"], null)
      worker_is_internal             = false
      publish_worker_addresses       = true
      sg_allow_ingress_boundary_9202 = try([local.tfvars_sg["boundary-egress-worker"]], null)
      sg_allow_ingress_vm_ssh        = local.tfvars_bastion_sg_ids
      sm_instance_guid               = local.secrets_manager_instance_guid
      sm_worker_secret_group_id      = try(ibm_sm_secret_group.boundary_worker[0].secret_group_id, null)
      vm_ssh_key_ids                 = local.tfvars_ssh_key_ids
      cloud_logs_instance_crn        = local.tfvars_cloud_logs_crn
    } : null
    "boundary-egress-worker" = local.boundary_secrets_exist ? {
      resource_group_id                      = var.resource_group_id
      vpc_id                                 = local.vpc_id
      worker_subnet_ids                      = local.tfvars_node_subnet_ids
      worker_security_group_id               = try(local.tfvars_sg["boundary-egress-worker"], null)
      boundary_upstream_from_ingress_workers = true
      sg_allow_ingress_vm_ssh                = local.tfvars_bastion_sg_ids
      sm_instance_guid                       = local.secrets_manager_instance_guid
      sm_worker_secret_group_id              = try(ibm_sm_secret_group.boundary_worker[0].secret_group_id, null)
      vm_ssh_key_ids                         = local.tfvars_ssh_key_ids
      cloud_logs_instance_crn                = local.tfvars_cloud_logs_crn
    } : null
  }
}

# The files hold identifiers and CRNs, never a secret's value.
resource "local_file" "product_tfvars" {
  for_each = toset([for product, inputs in local.product_tfvars : product if var.tfvars_output_directory != null && inputs != null])

  filename        = "${var.tfvars_output_directory}/${each.key}.auto.tfvars"
  file_permission = "0644"
  content = join("", [
    for name, value in local.product_tfvars[each.key] :
    format("%-${max([for n, v in local.product_tfvars[each.key] : length(n) if v != null]...)}s = %s\n", name, can(tolist(value)) ? "[${join(", ", [for item in value : jsonencode(item)])}]" : jsonencode(value))
    if value != null
  ])
}
