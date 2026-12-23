# All-in-one Example

This example uses the module once to deploy the prerequisite infrastructure for Terraform Enterprise, Vault Enterprise and Boundary Enterprise on IBM Cloud, as part of the HashiCorp Validated Design. The products share one instance of each service. Run it locally: copy `terraform.tfvars.example` to `terraform.tfvars`, set the values for the products you deploy, and leave the inputs of the others unset. A product can be added later by setting its inputs and applying again.

After the resources are deployed, pass the outputs of this configuration to the product modules.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.16 |
| <a name="requirement_ibm"></a> [ibm](#requirement\_ibm) | >= 2.12.0 |

## Modules

| Name | Source | Version |
| ---- | ------ | ------- |
| <a name="module_prereqs"></a> [prereqs](#module\_prereqs) | ../.. | n/a |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_friendly_name_prefix"></a> [friendly\_name\_prefix](#input\_friendly\_name\_prefix) | Friendly name prefix used for naming IBM Cloud resources. | `string` | n/a | yes |
| <a name="input_region"></a> [region](#input\_region) | IBM Cloud region to create resources in. | `string` | n/a | yes |
| <a name="input_resource_group_id"></a> [resource\_group\_id](#input\_resource\_group\_id) | ID of the resource group to create resources in. | `string` | n/a | yes |
| <a name="input_bastion_cidr_allow_ingress_ssh"></a> [bastion\_cidr\_allow\_ingress\_ssh](#input\_bastion\_cidr\_allow\_ingress\_ssh) | List of source CIDR ranges to allow inbound to bastion on port 22 (SSH). | `list(string)` | `[]` | no |
| <a name="input_boundary_database_password_secret_value"></a> [boundary\_database\_password\_secret\_value](#input\_boundary\_database\_password\_secret\_value) | Value of Boundary database admin password to create as Secrets Manager secret. When `null`, a password is generated with the other Boundary secrets. | `string` | `null` | no |
| <a name="input_boundary_license_secret_value"></a> [boundary\_license\_secret\_value](#input\_boundary\_license\_secret\_value) | Raw contents of the Boundary license file to create as Secrets Manager secret. | `string` | `null` | no |
| <a name="input_boundary_tls_ca_bundle_pem"></a> [boundary\_tls\_ca\_bundle\_pem](#input\_boundary\_tls\_ca\_bundle\_pem) | Boundary TLS CA bundle in PEM format, stored with the Boundary TLS certificate. | `string` | `null` | no |
| <a name="input_boundary_tls_cert_pem"></a> [boundary\_tls\_cert\_pem](#input\_boundary\_tls\_cert\_pem) | Boundary TLS certificate in PEM format to create as Secrets Manager imported certificate. | `string` | `null` | no |
| <a name="input_boundary_tls_privkey_pem"></a> [boundary\_tls\_privkey\_pem](#input\_boundary\_tls\_privkey\_pem) | Boundary TLS private key in PEM format, stored with the Boundary TLS certificate. | `string` | `null` | no |
| <a name="input_boundary_tls_public_cert_common_name"></a> [boundary\_tls\_public\_cert\_common\_name](#input\_boundary\_tls\_public\_cert\_common\_name) | Fully qualified domain name to order a Boundary TLS certificate for from a public certificate authority, in place of `boundary_tls_cert_pem`. The name must be in the Cloud Internet Services domain, and the Secrets Manager instance must be configured for public certificates. | `string` | `null` | no |
| <a name="input_cis_domain_name"></a> [cis\_domain\_name](#input\_cis\_domain\_name) | Name of the Cloud Internet Services domain to create, a registered domain or a subdomain delegated to it. Required if `create_cis_domain` is `true`. | `string` | `null` | no |
| <a name="input_cis_instance_crn"></a> [cis\_instance\_crn](#input\_cis\_instance\_crn) | CRN of existing Cloud Internet Services instance, for the domain and for validating public certificates. When `null`, an instance is created when `create_cis_domain` is `true`. The name servers of a domain belong to its instance. | `string` | `null` | no |
| <a name="input_cloud_logs_retention_days"></a> [cloud\_logs\_retention\_days](#input\_cloud\_logs\_retention\_days) | Number of days to retain logs within the Cloud Logs instance. | `number` | `30` | no |
| <a name="input_common_tags"></a> [common\_tags](#input\_common\_tags) | List of common tags for all taggable IBM Cloud resources. IBM Cloud stores tags in lowercase. | `list(string)` | `[]` | no |
| <a name="input_create_bastion"></a> [create\_bastion](#input\_create\_bastion) | Boolean to create a bastion virtual server instance. | `bool` | `false` | no |
| <a name="input_create_cis_domain"></a> [create\_cis\_domain](#input\_create\_cis\_domain) | Boolean to create a Cloud Internet Services domain for the public names of the products. The domain is pending until its name servers, in the `cis_name_servers` output, are set at the registrar or delegated from the parent domain. | `bool` | `false` | no |
| <a name="input_create_cloud_logs_instance"></a> [create\_cloud\_logs\_instance](#input\_create\_cloud\_logs\_instance) | Boolean to create a Cloud Logs instance to be used as a log forwarding destination. | `bool` | `false` | no |
| <a name="input_create_kms_key"></a> [create\_kms\_key](#input\_create\_kms\_key) | Boolean to create a Key Protect root key. | `bool` | `false` | no |
| <a name="input_create_public_certificate_configuration"></a> [create\_public\_certificate\_configuration](#input\_create\_public\_certificate\_configuration) | Boolean to configure the Secrets Manager instance to order public certificates from Let's Encrypt, validated through Cloud Internet Services. Configure each Secrets Manager instance once. | `bool` | `false` | no |
| <a name="input_create_snapshot_bucket"></a> [create\_snapshot\_bucket](#input\_create\_snapshot\_bucket) | Boolean to create an Object Storage bucket for snapshots. | `bool` | `false` | no |
| <a name="input_create_ssh_key"></a> [create\_ssh\_key](#input\_create\_ssh\_key) | Boolean to create a VPC SSH key. | `bool` | `false` | no |
| <a name="input_create_vault_seal_keystore"></a> [create\_vault\_seal\_keystore](#input\_create\_vault\_seal\_keystore) | Boolean to create a PKCS #11 keystore for the Vault seal on a Key Protect Dedicated instance. Requires the `ibmcloud` CLI with the `key-protect` plug-in, `bash`, `jq` and `script` where Terraform runs. | `bool` | `false` | no |
| <a name="input_create_vpc"></a> [create\_vpc](#input\_create\_vpc) | Boolean to create a VPC. | `bool` | `false` | no |
| <a name="input_key_protect_dedicated_key_directory"></a> [key\_protect\_dedicated\_key\_directory](#input\_key\_protect\_dedicated\_key\_directory) | Path of a directory that persists between runs, where the administrator signature key and master key share files of the Key Protect Dedicated instance are written, or were written when an existing instance was created. Losing these files loses control of the crypto units. | `string` | `null` | no |
| <a name="input_kms_key_alias"></a> [kms\_key\_alias](#input\_kms\_key\_alias) | Alias for Key Protect root key. | `string` | `null` | no |
| <a name="input_kms_key_rotation_interval_month"></a> [kms\_key\_rotation\_interval\_month](#input\_kms\_key\_rotation\_interval\_month) | Interval in months at which Key Protect rotates the root key. Must be between 1 and 12. Once set, a rotation policy cannot be removed with Terraform. | `number` | `null` | no |
| <a name="input_lets_encrypt_environment"></a> [lets\_encrypt\_environment](#input\_lets\_encrypt\_environment) | Let's Encrypt environment the account in `lets_encrypt_private_key` is registered in. Certificates from `staging` are not trusted. | `string` | `"production"` | no |
| <a name="input_lets_encrypt_private_key"></a> [lets\_encrypt\_private\_key](#input\_lets\_encrypt\_private\_key) | Private key of a registered Let's Encrypt account, in PEM format. Required if `create_public_certificate_configuration` is `true`. | `string` | `null` | no |
| <a name="input_ssh_public_key"></a> [ssh\_public\_key](#input\_ssh\_public\_key) | Public key material for VPC SSH key. | `string` | `null` | no |
| <a name="input_subnet_cidrs"></a> [subnet\_cidrs](#input\_subnet\_cidrs) | List of subnet CIDR ranges to create in VPC. Subnets are placed in zones in order, and each must be within the address prefix of its zone. | `list(string)` | `[]` | no |
| <a name="input_tfe_database_password_secret_value"></a> [tfe\_database\_password\_secret\_value](#input\_tfe\_database\_password\_secret\_value) | Value of TFE database password to create as Secrets Manager secret. | `string` | `null` | no |
| <a name="input_tfe_encryption_password_secret_value"></a> [tfe\_encryption\_password\_secret\_value](#input\_tfe\_encryption\_password\_secret\_value) | Value of TFE encryption password to create as Secrets Manager secret. | `string` | `null` | no |
| <a name="input_tfe_license_secret_value"></a> [tfe\_license\_secret\_value](#input\_tfe\_license\_secret\_value) | Raw contents of the TFE license file to create as Secrets Manager secret. | `string` | `null` | no |
| <a name="input_tfe_redis_password_secret_value"></a> [tfe\_redis\_password\_secret\_value](#input\_tfe\_redis\_password\_secret\_value) | Value of TFE Redis password to create as Secrets Manager secret. | `string` | `null` | no |
| <a name="input_tfe_tls_ca_bundle_pem"></a> [tfe\_tls\_ca\_bundle\_pem](#input\_tfe\_tls\_ca\_bundle\_pem) | TFE TLS CA bundle in PEM format, stored with the TFE TLS certificate. | `string` | `null` | no |
| <a name="input_tfe_tls_cert_pem"></a> [tfe\_tls\_cert\_pem](#input\_tfe\_tls\_cert\_pem) | TFE TLS certificate in PEM format to create as Secrets Manager imported certificate. | `string` | `null` | no |
| <a name="input_tfe_tls_privkey_pem"></a> [tfe\_tls\_privkey\_pem](#input\_tfe\_tls\_privkey\_pem) | TFE TLS private key in PEM format, stored with the TFE TLS certificate. | `string` | `null` | no |
| <a name="input_tfe_tls_public_cert_common_name"></a> [tfe\_tls\_public\_cert\_common\_name](#input\_tfe\_tls\_public\_cert\_common\_name) | Fully qualified domain name to order a TFE TLS certificate for from a public certificate authority, in place of `tfe_tls_cert_pem`. The name must be in the Cloud Internet Services domain, and the Secrets Manager instance must be configured for public certificates. | `string` | `null` | no |
| <a name="input_vault_license_secret_value"></a> [vault\_license\_secret\_value](#input\_vault\_license\_secret\_value) | Raw contents of the Vault license file to create as Secrets Manager secret. | `string` | `null` | no |
| <a name="input_vault_tls_ca_bundle_pem"></a> [vault\_tls\_ca\_bundle\_pem](#input\_vault\_tls\_ca\_bundle\_pem) | Vault TLS CA bundle in PEM format, stored with the Vault TLS certificate. | `string` | `null` | no |
| <a name="input_vault_tls_cert_pem"></a> [vault\_tls\_cert\_pem](#input\_vault\_tls\_cert\_pem) | Vault TLS certificate in PEM format to create as Secrets Manager imported certificate. | `string` | `null` | no |
| <a name="input_vault_tls_privkey_pem"></a> [vault\_tls\_privkey\_pem](#input\_vault\_tls\_privkey\_pem) | Vault TLS private key in PEM format, stored with the Vault TLS certificate. | `string` | `null` | no |
| <a name="input_vault_tls_public_cert_common_name"></a> [vault\_tls\_public\_cert\_common\_name](#input\_vault\_tls\_public\_cert\_common\_name) | Fully qualified domain name to order a Vault TLS certificate for from a public certificate authority, in place of `vault_tls_cert_pem`. The name must be in the Cloud Internet Services domain, and the Secrets Manager instance must be configured for public certificates. | `string` | `null` | no |
| <a name="input_vpc_address_prefix_cidrs"></a> [vpc\_address\_prefix\_cidrs](#input\_vpc\_address\_prefix\_cidrs) | List of address prefix CIDR ranges to create in VPC, one per zone, in zone order. | `list(string)` | `[]` | no |
| <a name="input_vsi_host_distribution"></a> [vsi\_host\_distribution](#input\_vsi\_host\_distribution) | Base distribution to use when resolving the module's shared virtual server image output. Valid values are `rhel` and `ubuntu`. | `string` | `"rhel"` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_bastion_private_ip"></a> [bastion\_private\_ip](#output\_bastion\_private\_ip) | Private IP of bastion instance. |
| <a name="output_bastion_public_ip"></a> [bastion\_public\_ip](#output\_bastion\_public\_ip) | Floating IP of bastion instance. |
| <a name="output_boundary_database_password_secret_crn"></a> [boundary\_database\_password\_secret\_crn](#output\_boundary\_database\_password\_secret\_crn) | CRN of Boundary database admin password Secrets Manager secret. |
| <a name="output_boundary_database_user_password_secret_crn"></a> [boundary\_database\_user\_password\_secret\_crn](#output\_boundary\_database\_user\_password\_secret\_crn) | CRN of the Secrets Manager secret that holds the password of the database user the Boundary controllers connect as. |
| <a name="output_boundary_license_secret_crn"></a> [boundary\_license\_secret\_crn](#output\_boundary\_license\_secret\_crn) | CRN of Boundary license Secrets Manager secret. |
| <a name="output_boundary_secret_group_id"></a> [boundary\_secret\_group\_id](#output\_boundary\_secret\_group\_id) | ID of the Secrets Manager secret group that holds the Boundary secrets, for scoping the Boundary controllers' access. |
| <a name="output_boundary_tls_secret_crn"></a> [boundary\_tls\_secret\_crn](#output\_boundary\_tls\_secret\_crn) | CRN of Boundary TLS Secrets Manager imported certificate secret. |
| <a name="output_boundary_worker_secret_group_id"></a> [boundary\_worker\_secret\_group\_id](#output\_boundary\_worker\_secret\_group\_id) | ID of the Secrets Manager secret group for the Boundary workers' secrets. |
| <a name="output_cis_domain_id"></a> [cis\_domain\_id](#output\_cis\_domain\_id) | ID of the Cloud Internet Services domain. |
| <a name="output_cis_instance_crn"></a> [cis\_instance\_crn](#output\_cis\_instance\_crn) | CRN of the Cloud Internet Services instance. |
| <a name="output_cis_name_servers"></a> [cis\_name\_servers](#output\_cis\_name\_servers) | Name servers of the Cloud Internet Services domain, to set at the registrar or delegate to from the parent domain. |
| <a name="output_cloud_logs_instance_crn"></a> [cloud\_logs\_instance\_crn](#output\_cloud\_logs\_instance\_crn) | CRN of the Cloud Logs instance. |
| <a name="output_cloud_logs_instance_guid"></a> [cloud\_logs\_instance\_guid](#output\_cloud\_logs\_instance\_guid) | GUID of the Cloud Logs instance. |
| <a name="output_cos_instance_id"></a> [cos\_instance\_id](#output\_cos\_instance\_id) | CRN of the Object Storage instance holding the snapshot bucket. |
| <a name="output_key_protect_instance_guid"></a> [key\_protect\_instance\_guid](#output\_key\_protect\_instance\_guid) | GUID of the Key Protect instance holding the root key. |
| <a name="output_kms_key_crn"></a> [kms\_key\_crn](#output\_kms\_key\_crn) | CRN of the Key Protect root key. |
| <a name="output_product_security_group_ids"></a> [product\_security\_group\_ids](#output\_product\_security\_group\_ids) | Map of the security groups created for the products to their IDs, keyed by role. |
| <a name="output_secrets_manager_instance_guid"></a> [secrets\_manager\_instance\_guid](#output\_secrets\_manager\_instance\_guid) | GUID of the Secrets Manager instance holding the secrets. |
| <a name="output_snapshot_bucket_crn"></a> [snapshot\_bucket\_crn](#output\_snapshot\_bucket\_crn) | CRN of the Object Storage bucket for snapshots. |
| <a name="output_snapshot_bucket_name"></a> [snapshot\_bucket\_name](#output\_snapshot\_bucket\_name) | Name of the Object Storage bucket for snapshots. |
| <a name="output_ssh_key_id"></a> [ssh\_key\_id](#output\_ssh\_key\_id) | ID of the VPC SSH key. |
| <a name="output_subnet_ids"></a> [subnet\_ids](#output\_subnet\_ids) | Subnet IDs, in the order of `subnet_cidrs`. |
| <a name="output_subnet_zones"></a> [subnet\_zones](#output\_subnet\_zones) | Zones of the subnets, in the order of `subnet_cidrs`. |
| <a name="output_tfe_database_password_secret_crn"></a> [tfe\_database\_password\_secret\_crn](#output\_tfe\_database\_password\_secret\_crn) | CRN of TFE database password Secrets Manager secret. |
| <a name="output_tfe_encryption_password_secret_crn"></a> [tfe\_encryption\_password\_secret\_crn](#output\_tfe\_encryption\_password\_secret\_crn) | CRN of TFE encryption password Secrets Manager secret. |
| <a name="output_tfe_license_secret_crn"></a> [tfe\_license\_secret\_crn](#output\_tfe\_license\_secret\_crn) | CRN of TFE license Secrets Manager secret. |
| <a name="output_tfe_redis_password_secret_crn"></a> [tfe\_redis\_password\_secret\_crn](#output\_tfe\_redis\_password\_secret\_crn) | CRN of TFE Redis password Secrets Manager secret. |
| <a name="output_tfe_tls_secret_crn"></a> [tfe\_tls\_secret\_crn](#output\_tfe\_tls\_secret\_crn) | CRN of TFE TLS Secrets Manager imported certificate secret. |
| <a name="output_vault_license_secret_crn"></a> [vault\_license\_secret\_crn](#output\_vault\_license\_secret\_crn) | CRN of Vault license Secrets Manager secret. |
| <a name="output_vault_seal_api_key_secret_crn"></a> [vault\_seal\_api\_key\_secret\_crn](#output\_vault\_seal\_api\_key\_secret\_crn) | CRN of the Secrets Manager secret holding the API key of the Vault seal service ID. |
| <a name="output_vault_seal_keystore_id"></a> [vault\_seal\_keystore\_id](#output\_vault\_seal\_keystore\_id) | ID of the PKCS #11 keystore for the Vault seal. |
| <a name="output_vault_seal_pin_secret_crn"></a> [vault\_seal\_pin\_secret\_crn](#output\_vault\_seal\_pin\_secret\_crn) | CRN of the Secrets Manager secret holding the PIN of the Vault seal keystore user. |
| <a name="output_vault_seal_pkcs11_endpoint"></a> [vault\_seal\_pkcs11\_endpoint](#output\_vault\_seal\_pkcs11\_endpoint) | Private PKCS #11 endpoint, as host and port, of the Key Protect Dedicated instance. |
| <a name="output_vault_secret_group_id"></a> [vault\_secret\_group\_id](#output\_vault\_secret\_group\_id) | ID of the Secrets Manager secret group holding the Vault secrets. |
| <a name="output_vault_tls_secret_crn"></a> [vault\_tls\_secret\_crn](#output\_vault\_tls\_secret\_crn) | CRN of Vault TLS Secrets Manager imported certificate secret. |
| <a name="output_vpc_id"></a> [vpc\_id](#output\_vpc\_id) | VPC ID. |
| <a name="output_vsi_image_id"></a> [vsi\_image\_id](#output\_vsi\_image\_id) | Image ID resolved for the selected `vsi_host_distribution`. |
<!-- END_TF_DOCS -->
