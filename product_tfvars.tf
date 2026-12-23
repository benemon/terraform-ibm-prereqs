# Copyright IBM Corp. 2026
# SPDX-License-Identifier: MPL-2.0

#------------------------------------------------------------------------------
# Inputs for the product modules, as tfvars files
#------------------------------------------------------------------------------
locals {
  # With two subnets a zone, the first of each zone hold the nodes and the second the load balancers.
  tfvars_zone_count      = length(distinct(ibm_is_subnet.main[*].zone))
  tfvars_split_subnets   = local.tfvars_zone_count > 0 && length(ibm_is_subnet.main) >= 2 * local.tfvars_zone_count
  tfvars_node_subnet_ids = local.tfvars_split_subnets ? slice(ibm_is_subnet.main[*].id, 0, local.tfvars_zone_count) : null
  tfvars_lb_subnet_ids   = local.tfvars_split_subnets ? slice(ibm_is_subnet.main[*].id, local.tfvars_zone_count, 2 * local.tfvars_zone_count) : null
  tfvars_ssh_key_ids     = var.create_ssh_key ? [ibm_is_ssh_key.this[0].id] : null
  tfvars_bastion_sg_ids  = var.create_bastion ? [ibm_is_security_group.bastion[0].id] : null
  tfvars_cloud_logs_crn  = try(ibm_resource_instance.cloud_logs[0].id, null)
  tfvars_cis_domain_id   = try(ibm_cis_domain.this[0].domain_id, null)

  # Each map is keyed by the product module's own input names.
  product_tfvars = {
    "vault" = local.vault_secrets_exist ? {
      resource_group_id                  = var.resource_group_id
      net_vpc_id                         = local.vpc_id
      net_vault_subnet_ids               = local.tfvars_node_subnet_ids
      net_lb_subnet_ids                  = local.tfvars_lb_subnet_ids
      net_ingress_ssh_security_group_ids = local.tfvars_bastion_sg_ids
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
    } : null
    "boundary-controller" = local.boundary_secrets_exist ? {
      resource_group_id                      = var.resource_group_id
      vpc_id                                 = local.vpc_id
      controller_subnet_ids                  = local.tfvars_node_subnet_ids
      api_lb_subnet_ids                      = local.tfvars_lb_subnet_ids
      sg_allow_ingress_vm_ssh                = local.tfvars_bastion_sg_ids
      sm_boundary_license_crn                = try(ibm_sm_arbitrary_secret.boundary_license[0].crn, null)
      sm_boundary_tls_crn                    = try(ibm_sm_public_certificate.boundary_tls[0].crn, ibm_sm_imported_certificate.boundary_tls[0].crn, null)
      sm_boundary_database_password_crn      = try(ibm_sm_arbitrary_secret.boundary_database_password[0].crn, null)
      sm_boundary_database_user_password_crn = try(ibm_sm_arbitrary_secret.boundary_database_user_password[0].crn, null)
      sm_boundary_secret_group_id            = try(ibm_sm_secret_group.boundary[0].secret_group_id, null)
      key_protect_instance_guid              = local.key_protect_instance_guid
      vm_ssh_key_ids                         = local.tfvars_ssh_key_ids
      vm_volume_encryption_key_crn           = local.kms_key_crn
      cloud_logs_instance_crn                = local.tfvars_cloud_logs_crn
      cos_instance_crn                       = local.cos_instance_crn
      cis_instance_crn                       = local.cis_instance_crn
      cis_domain_id                          = local.tfvars_cis_domain_id
    } : null
    "boundary-worker" = local.boundary_secrets_exist ? {
      resource_group_id         = var.resource_group_id
      vpc_id                    = local.vpc_id
      worker_subnet_ids         = local.tfvars_node_subnet_ids
      sg_allow_ingress_vm_ssh   = local.tfvars_bastion_sg_ids
      key_protect_instance_guid = local.key_protect_instance_guid
      vm_ssh_key_ids            = local.tfvars_ssh_key_ids
      cloud_logs_instance_crn   = local.tfvars_cloud_logs_crn
    } : null
  }
}

# The files hold identifiers and CRNs, never a secret's value.
resource "local_file" "product_tfvars" {
  for_each = toset([for product, inputs in local.product_tfvars : product if var.tfvars_output_directory != null && inputs != null])

  filename        = "${var.tfvars_output_directory}/${each.key}.auto.tfvars"
  file_permission = "0644"
  content = join("", [
    for name, value in local.product_tfvars[each.key] : "${name} = ${jsonencode(value)}\n" if value != null
  ])
}
