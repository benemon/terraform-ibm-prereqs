# CI Test - Default

Applies the module in a real IBM Cloud account with the network, bastion, encryption key, TFE secrets, Nomad TLS, snapshot bucket and log destination on, and the Vault seal keystore when `create_vault_seal_keystore` is `true`. Set the variables in `terraform.tfvars`.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.16 |
| <a name="requirement_ibm"></a> [ibm](#requirement\_ibm) | >= 2.12.0 |
| <a name="requirement_random"></a> [random](#requirement\_random) | >= 3.6.2 |
| <a name="requirement_tls"></a> [tls](#requirement\_tls) | >= 4.0.0 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_ibm"></a> [ibm](#provider\_ibm) | >= 2.12.0 |
| <a name="provider_random"></a> [random](#provider\_random) | >= 3.6.2 |
| <a name="provider_tls"></a> [tls](#provider\_tls) | >= 4.0.0 |

## Modules

| Name | Source | Version |
| ---- | ------ | ------- |
| <a name="module_prereqs"></a> [prereqs](#module\_prereqs) | ../.. | n/a |

## Resources

| Name | Type |
| ---- | ---- |
| [ibm_is_instance.private](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/is_instance) | resource |
| [ibm_is_security_group.private](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/is_security_group) | resource |
| [ibm_is_security_group_rule.private_allow_egress_all](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/is_security_group_rule) | resource |
| [ibm_is_security_group_rule.private_allow_ingress_ssh_from_bastion](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/is_security_group_rule) | resource |
| [random_bytes.suffix](https://registry.terraform.io/providers/hashicorp/random/latest/docs/resources/bytes) | resource |
| [tls_private_key.ssh](https://registry.terraform.io/providers/hashicorp/tls/latest/docs/resources/private_key) | resource |
| [tls_private_key.tfe](https://registry.terraform.io/providers/hashicorp/tls/latest/docs/resources/private_key) | resource |
| [tls_self_signed_cert.tfe](https://registry.terraform.io/providers/hashicorp/tls/latest/docs/resources/self_signed_cert) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_bastion_cidr_allow_ingress_ssh"></a> [bastion\_cidr\_allow\_ingress\_ssh](#input\_bastion\_cidr\_allow\_ingress\_ssh) | List of source CIDR ranges to allow inbound to bastion on port 22 (SSH). | `list(string)` | n/a | yes |
| <a name="input_region"></a> [region](#input\_region) | IBM Cloud region to run the test in. | `string` | n/a | yes |
| <a name="input_resource_group_id"></a> [resource\_group\_id](#input\_resource\_group\_id) | ID of the resource group to run the test in. | `string` | n/a | yes |
| <a name="input_create_vault_seal_keystore"></a> [create\_vault\_seal\_keystore](#input\_create\_vault\_seal\_keystore) | Boolean to include the Key Protect Dedicated keystore, which needs the `ibmcloud` CLI where the test runs. | `bool` | `false` | no |
| <a name="input_key_protect_dedicated_key_directory"></a> [key\_protect\_dedicated\_key\_directory](#input\_key\_protect\_dedicated\_key\_directory) | Directory for the Key Protect Dedicated key files when `create_vault_seal_keystore` is `true`. | `string` | `null` | no |
| <a name="input_secrets_manager_plan"></a> [secrets\_manager\_plan](#input\_secrets\_manager\_plan) | Plan of the Secrets Manager instance. | `string` | `"trial"` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_bastion_private_ip"></a> [bastion\_private\_ip](#output\_bastion\_private\_ip) | Private IP of bastion instance. |
| <a name="output_bastion_public_ip"></a> [bastion\_public\_ip](#output\_bastion\_public\_ip) | Floating IP of bastion instance. |
| <a name="output_bastion_security_group_id"></a> [bastion\_security\_group\_id](#output\_bastion\_security\_group\_id) | Security group ID of bastion instance. |
| <a name="output_cloud_logs_instance_crn"></a> [cloud\_logs\_instance\_crn](#output\_cloud\_logs\_instance\_crn) | CRN of the Cloud Logs instance. |
| <a name="output_cloud_logs_instance_guid"></a> [cloud\_logs\_instance\_guid](#output\_cloud\_logs\_instance\_guid) | GUID of the Cloud Logs instance. |
| <a name="output_cos_instance_id"></a> [cos\_instance\_id](#output\_cos\_instance\_id) | CRN of the Object Storage instance holding the snapshot bucket. |
| <a name="output_key_protect_dedicated_instance_guid"></a> [key\_protect\_dedicated\_instance\_guid](#output\_key\_protect\_dedicated\_instance\_guid) | GUID of the Key Protect Dedicated instance holding the Vault seal keystore. |
| <a name="output_key_protect_instance_guid"></a> [key\_protect\_instance\_guid](#output\_key\_protect\_instance\_guid) | GUID of the Key Protect instance holding the root key. |
| <a name="output_kms_key_crn"></a> [kms\_key\_crn](#output\_kms\_key\_crn) | CRN of the Key Protect root key. |
| <a name="output_kms_key_id"></a> [kms\_key\_id](#output\_kms\_key\_id) | ID of the Key Protect root key. |
| <a name="output_nomad_tls_secret_crn"></a> [nomad\_tls\_secret\_crn](#output\_nomad\_tls\_secret\_crn) | CRN of Nomad TLS Secrets Manager imported certificate secret. |
| <a name="output_private_instance_ip"></a> [private\_instance\_ip](#output\_private\_instance\_ip) | Private IP of the instance with no floating IP. |
| <a name="output_public_gateway_ids"></a> [public\_gateway\_ids](#output\_public\_gateway\_ids) | Public gateway IDs. |
| <a name="output_secrets_manager_instance_guid"></a> [secrets\_manager\_instance\_guid](#output\_secrets\_manager\_instance\_guid) | GUID of the Secrets Manager instance holding the secrets. |
| <a name="output_snapshot_bucket_crn"></a> [snapshot\_bucket\_crn](#output\_snapshot\_bucket\_crn) | CRN of the Object Storage bucket for snapshots. |
| <a name="output_snapshot_bucket_name"></a> [snapshot\_bucket\_name](#output\_snapshot\_bucket\_name) | Name of the Object Storage bucket for snapshots. |
| <a name="output_ssh_key_fingerprint"></a> [ssh\_key\_fingerprint](#output\_ssh\_key\_fingerprint) | Fingerprint of the VPC SSH key. |
| <a name="output_ssh_key_id"></a> [ssh\_key\_id](#output\_ssh\_key\_id) | ID of the VPC SSH key. |
| <a name="output_ssh_private_key_pem"></a> [ssh\_private\_key\_pem](#output\_ssh\_private\_key\_pem) | Private key of the SSH key the test generates, for reaching the bastion. |
| <a name="output_subnet_ids"></a> [subnet\_ids](#output\_subnet\_ids) | Subnet IDs, in the order of `subnet_cidrs`. |
| <a name="output_subnet_zones"></a> [subnet\_zones](#output\_subnet\_zones) | Zones of the subnets, in the order of `subnet_cidrs`. |
| <a name="output_tfe_database_password_secret_crn"></a> [tfe\_database\_password\_secret\_crn](#output\_tfe\_database\_password\_secret\_crn) | CRN of TFE database password Secrets Manager secret. |
| <a name="output_tfe_encryption_password_secret_crn"></a> [tfe\_encryption\_password\_secret\_crn](#output\_tfe\_encryption\_password\_secret\_crn) | CRN of TFE encryption password Secrets Manager secret. |
| <a name="output_tfe_license_secret_crn"></a> [tfe\_license\_secret\_crn](#output\_tfe\_license\_secret\_crn) | CRN of TFE license Secrets Manager secret. |
| <a name="output_tfe_redis_password_secret_crn"></a> [tfe\_redis\_password\_secret\_crn](#output\_tfe\_redis\_password\_secret\_crn) | CRN of TFE Redis password Secrets Manager secret. |
| <a name="output_tfe_tls_secret_crn"></a> [tfe\_tls\_secret\_crn](#output\_tfe\_tls\_secret\_crn) | CRN of TFE TLS Secrets Manager imported certificate secret. |
| <a name="output_vault_seal_api_key_secret_crn"></a> [vault\_seal\_api\_key\_secret\_crn](#output\_vault\_seal\_api\_key\_secret\_crn) | CRN of the Secrets Manager secret holding the API key of the Vault seal service ID. |
| <a name="output_vault_seal_keystore_id"></a> [vault\_seal\_keystore\_id](#output\_vault\_seal\_keystore\_id) | ID of the PKCS #11 keystore for the Vault seal. |
| <a name="output_vault_seal_pin_secret_crn"></a> [vault\_seal\_pin\_secret\_crn](#output\_vault\_seal\_pin\_secret\_crn) | CRN of the Secrets Manager secret holding the PIN of the Vault seal keystore user. |
| <a name="output_vault_seal_pkcs11_endpoint"></a> [vault\_seal\_pkcs11\_endpoint](#output\_vault\_seal\_pkcs11\_endpoint) | Private PKCS #11 endpoint, as host and port, of the Key Protect Dedicated instance. |
| <a name="output_vpc_id"></a> [vpc\_id](#output\_vpc\_id) | VPC ID. |
| <a name="output_vsi_image_id"></a> [vsi\_image\_id](#output\_vsi\_image\_id) | Image ID resolved for the selected `vsi_host_distribution`. |
<!-- END_TF_DOCS -->
