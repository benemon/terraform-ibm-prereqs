# terraform-ibm-prereqs

Terraform module that creates the IBM Cloud resources the HashiCorp Validated Design modules need before they are deployed: network, SSH key, encryption key, secrets, snapshot bucket and log destination. It covers Terraform Enterprise, Vault, Boundary, Nomad and Consul.

Every feature is off by default. Set the `create_*` inputs and secret values for the product you are deploying; the `examples` directory has one configuration per product.

## What it creates

| Feature | Inputs | Resources |
|---------|--------|-----------|
| Network | `create_vpc`, or `vpc_id` for the subnets and gateways alone | VPC, one address prefix per zone, subnets, one public gateway per zone |
| Bastion | `create_bastion` | Virtual server instance with a floating IP and a security group allowing SSH from `bastion_cidr_allow_ingress_ssh`; password logins are refused |
| SSH key | `create_ssh_key` | VPC SSH key |
| Encryption key | `create_kms_key` | Key Protect instance, root key, alias, rotation policy and service authorizations |
| Secrets | any `*_secret_value` or `*_tls_cert_pem` | Secrets Manager instance, one secret group per product, arbitrary secrets and one imported certificate per product |
| Vault seal | `create_vault_seal_keystore` | Key Protect Dedicated instance, PKCS #11 keystore, service ID and API key |
| Snapshot bucket | `create_snapshot_bucket` | Object Storage instance and bucket |
| Public domain | `create_cis_domain` | Cloud Internet Services instance and domain |
| Private zone | `create_dns_zone` | DNS Services instance and a private zone the VPC resolves |
| Public certificates | `create_public_certificate_configuration`, `*_tls_public_cert_common_name` | Secrets Manager certificate authority and DNS configurations, and one public certificate per product |
| Log destination | `create_cloud_logs_instance`, or `cloud_logs_instance_crn` for an existing instance | Cloud Logs instance |
| Nomad TLS | `create_nomad_tls_self_signed` | Self-signed CA and server certificate, stored as an imported certificate and written as PEM files to `./certs` |

Key Protect, Key Protect Dedicated, Secrets Manager, Object Storage and Cloud Logs are service instances that are billed while they exist. All but Cloud Logs can be created by this module or supplied as an existing instance (`key_protect_instance_guid`, `key_protect_dedicated_instance_guid`, `secrets_manager_instance_guid`, `cos_instance_id`).

IBM Cloud keeps a deleted service instance in reclamation for seven days. A deleted Secrets Manager instance stays registered against the root key for that time, so `kms_key_force_delete` defaults to `true` to let `terraform destroy` complete in one run. Set it to `false` to have Key Protect refuse to delete a key that still has registrations.

A new Secrets Manager instance is reported ready before its address resolves. After creating one the module waits, on the machine running Terraform, until the address resolves there, for up to 30 minutes: a resolver that was asked too early can hold the failed lookup for several minutes. If the wait itself fails, Terraform does not repeat it: wait until the address resolves before applying again.

## Shared service instances

One instance of each service serves every product. The secrets of all products go into one Secrets Manager instance, each product in its own secret group. Boundary has a second group for its workers, and TFE a second group, `<prefix>-tfe-operator`, for the database admin password, which no TFE instance reads.

Apply this module once for all the products you deploy, and add a product by setting its inputs in the same configuration. The products then share the instances without anything being passed between configurations.

Each instance is created by this module unless you supply your own:

| Service | Input for an existing instance |
|---------|--------------------------------|
| Key Protect | `key_protect_instance_guid` |
| Key Protect Dedicated | `key_protect_dedicated_instance_guid` |
| Secrets Manager | `secrets_manager_instance_guid` |
| Object Storage | `cos_instance_id` |
| Cloud Internet Services | `cis_instance_crn` |

An existing Secrets Manager instance must have a public endpoint, which this module reaches from the machine running Terraform. An existing Key Protect instance must already be authorized for VPC block storage, and an existing Object Storage instance for Key Protect: an authorization that names only the instances can exist once, so this module creates it only with the instance.

When `create_vault_seal_keystore` is `true`, the root key for encryption at rest and for the Boundary `ibmkp` KMS is created in the Key Protect Dedicated instance, and no standard Key Protect instance is created.

## Public names and certificates

`create_cis_domain` creates a Cloud Internet Services domain for the public names of the products. The domain is pending until its name servers, in the `cis_name_servers` output, are set at the registrar, or delegated from the parent domain with one NS record for each. The name servers belong to the Cloud Internet Services instance, so the delegation is made once and holds for as long as the instance exists.

`create_dns_zone` creates a private zone that only the VPC resolves, and the product tfvars files carry its IDs. Set a product's `create_<product>_dns_record` to put its name there and leave its public record off: people then reach the product through Boundary. A private zone hides a public domain of the same name from the VPC, so a public Boundary name needs both records.

`create_public_certificate_configuration` configures Secrets Manager to order certificates from Let's Encrypt and to validate them through the domain. It needs the private key of a registered Let's Encrypt account in `lets_encrypt_private_key`; see [Preparing to order public certificates](https://cloud.ibm.com/docs/secrets-manager?topic=secrets-manager-prepare-order-certificates) for how to create one.

A product then takes a public certificate in place of an imported one:

```hcl
create_cis_domain                       = true
cis_domain_name                         = "example.com"
create_public_certificate_configuration = true
lets_encrypt_private_key                = file("lets-encrypt-account.pem")

vault_tls_public_cert_common_name    = "vault.example.com"
boundary_tls_public_cert_common_name = "boundary.example.com"
tfe_tls_public_cert_common_name      = "tfe.example.com"
```

Apply in two steps: first without the `*_tls_public_cert_common_name` inputs, then, once the name servers are set and the domain is active, with them. Secrets Manager renews the certificates. The `*_tls_secret_crn` outputs are the same for either kind of certificate.

## Where to run it

Run this module from a workstation or another machine you control. It cannot run as a remote run in HCP Terraform or Terraform Enterprise. The modules that consume its outputs can run anywhere: they receive only IDs, CRNs and endpoints.

Requirements on the machine running Terraform:

- Terraform 1.16 or later.
- IBM Cloud credentials for the `IBM-Cloud/ibm` provider, for example `IC_API_KEY`.
- Network access to the public endpoints of the services created. `secrets_manager_service_endpoints` defaults to `public-and-private` for this reason.

## Usage

1. Choose an example. `all-in-one` deploys the prerequisites of every product from one configuration; the others deploy those of one product:

   ```
   examples/
   ├── all-in-one/
   ├── boundary/
   ├── consul/
   ├── nomad/
   ├── tfe-vm/
   └── vault-enterprise/
   ```

1. Copy `terraform.tfvars.example` to `terraform.tfvars` and set the values.
1. Run `terraform init` and `terraform apply`.
1. Pass the outputs to the product module.

### Images

The module resolves the newest IBM stock image of the newest release in the provider's region for `vsi_host_distribution` (Red Hat Enterprise Linux or Ubuntu) and outputs it as `vsi_image_id`, for the bastion and for the product modules.

### Updating machine images

Each product module chooses its own image: the newest IBM stock image of its distribution, unless its `vm_image_id` input names one. The tfvars files this module writes set no image, so nothing here needs changing when IBM publishes a new one.

A running instance keeps the image it booted with. A newer stock image shows no change in a plan, and reaches an instance only when that instance is replaced. To move a product to the current image, replace its instances one at a time and check each is healthy before the next:

```shell
terraform apply -replace='module.vault.ibm_is_instance.main[0]'
```

The resource is `ibm_is_instance.main` in the Vault module, `ibm_is_instance.controller` and `ibm_is_instance.worker` in the Boundary modules, and `ibm_is_instance.tfe` in the Terraform Enterprise module. Each product module's README says what a replaced instance keeps.

To hold a product on one image, or to use a custom image, set `vm_image_id` in that product's own tfvars; replacing an instance then boots that image. Take the ID of the current stock image from this module's `vsi_image_id` output.

The bastion is different: it follows the newest stock image, so an apply of this module after IBM publishes one replaces the bastion. Set `bastion_image_id` to hold it on one image.

### Network

IBM Cloud has no public or private subnet type. A subnet reaches the internet through the public gateway of its zone, and receives traffic only through a floating IP or a public load balancer. This module therefore takes one list of subnets.

Each subnet must sit inside the address prefix of its zone. Prefixes and subnets are assigned to zones in list order:

```hcl
vpc_address_prefix_cidrs = ["10.0.0.0/20", "10.0.16.0/20", "10.0.32.0/20"]
subnet_cidrs             = ["10.0.1.0/24", "10.0.17.0/24", "10.0.33.0/24"]
```

A list longer than the number of zones continues from the first zone. The Vault module takes its load balancer subnets apart from its node subnets, so a Vault deployment needs two subnets a zone:

```hcl
subnet_cidrs = ["10.0.1.0/24", "10.0.17.0/24", "10.0.33.0/24", "10.0.2.0/24", "10.0.18.0/24", "10.0.34.0/24"]
```

The first three `subnet_ids` are then the Vault module's `net_vault_subnet_ids` and the last three its `net_lb_subnet_ids`.

#### Existing VPC

With `create_vpc = false` and a `vpc_id`, the module creates its subnets and public gateways in that VPC. It creates no address prefixes there: each entry of `subnet_cidrs` must sit inside an existing prefix of its zone and clear of the VPC's existing subnets, which the module does not use or change.

```hcl
create_vpc   = false
vpc_id       = "<vpc-id>"
subnet_cidrs = ["10.242.10.0/24", "10.242.74.0/24", "10.242.138.0/24"]
```

A VPC has one public gateway a zone. The module either creates the gateway of every zone it places a subnet in, or is given all of them; it does not manage part of a set.

| Zones used already have | Set |
|-------------------------|-----|
| No public gateway | Nothing: `create_public_gateways` is `true` by default |
| A public gateway each | `public_gateway_ids`, one a zone in zone order |
| A public gateway in some | Delete those gateways first, or create the missing ones and set `public_gateway_ids` |

With subnets of your own, leave `subnet_cidrs` empty and pass your subnet IDs to the product modules.

### Security groups for the products

For each product it holds secrets for, including TFE, the module creates one empty security group for each of the product's roles, and outputs them as `product_security_group_ids`. The product modules take their own group's ID and add their rules to it. Because the groups exist before any product is deployed, a product's rules can name another product's group from the start: Vault's and TFE's load balancers admit the Boundary egress workers, Vault's admits the TFE instances, and the Boundary controllers admit the ingress workers.

### Inputs for the product modules

Set `tfvars_output_directory` to an existing directory and the module writes one file there for each product it holds secrets for:

| File | For |
|------|-----|
| `vault.auto.tfvars` | `terraform-ibm-vault-enterprise-hvd` |
| `boundary-controller.auto.tfvars` | `terraform-ibm-boundary-enterprise-controller-hvd` |
| `tfe.auto.tfvars` | `terraform-ibm-terraform-enterprise-hvd` |
| `boundary-ingress-worker.auto.tfvars` | `terraform-ibm-boundary-enterprise-worker-hvd`, for workers that clients reach |
| `boundary-egress-worker.auto.tfvars` | `terraform-ibm-boundary-enterprise-worker-hvd`, for workers that reach the targets |

Each file sets the inputs of that module that this module creates, under the module's own input names: the VPC and subnets, the product's own security groups and the groups it admits, secret references, key and log instances, and the SSH key. Copy it beside the product's configuration, where Terraform loads it without being told to, and set the remaining inputs in `terraform.tfvars`. The files hold identifiers, never a secret's value.

The subnet inputs are written when there are two subnets a zone: the first of each zone for the nodes and the second for the load balancers. The Boundary workers need nothing from the controller module's outputs: both modules are given the worker secret group this module creates, where the controller module leaves the workers' settings. The ingress workers' deployment leaves their addresses there too, and the egress workers' deployment reads them: deploy the controllers, then the ingress workers, then the egress workers.

### Secrets

Each secret's CRN is an output. A CRN carries the region, the Secrets Manager instance and the secret ID, so a product module needs one reference per secret.

TLS material is stored as one imported certificate per product holding the certificate, private key and CA bundle. Pass the PEM contents unencoded.

Secrets Manager takes 5 to 15 minutes to provision.

Whether a secret is created depends on whether its value is `null`, so secret values and PEM contents must be known when Terraform plans. A value produced by another resource in the same run, such as `random_password`, fails with `Invalid count argument`; apply that resource first or pass the value in.

When `create_kms_key` is `true` and the module creates the Secrets Manager instance, it authorizes Secrets Manager instances in `resource_group_id` to use the Key Protect instance. The authorization cannot name the instance, because Secrets Manager reads the key while it is being provisioned. An existing Object Storage instance passed as `cos_instance_id` must already be authorized to use the Key Protect instance.

### Tags

`common_tags` is a list of strings such as `["environment:test"]`. IBM Cloud stores tags in lowercase, so the module rejects tags that are not.

## Vault seal with Key Protect Dedicated

Vault has no seal for the standard Key Protect service. `create_vault_seal_keystore` creates a Key Protect Dedicated instance and a PKCS #11 keystore that the Vault `pkcs11` seal can use, and stores the keystore user's PIN and a service ID API key in Secrets Manager.

The `IBM-Cloud/ibm` provider cannot initialise a Dedicated instance or create a keystore, so the module runs the `ibmcloud` CLI: through Terraform actions when the instance or the keystore is created and before either is destroyed, and on every plan to read the keystore ID. This adds requirements on the machine running Terraform:

- The `ibmcloud` CLI, logged in to the target account, with the `key-protect` plug-in (0.12.4 or later).
- `bash`, `jq` and `script`.
- `key_protect_dedicated_key_directory`: a directory that persists. The administrator signature key and master key share files are written there. Keep it and back it up: without these files the crypto units cannot be administered and the instance cannot be destroyed by Terraform.

When `create_kms_key` is also `true`, the root key for encryption at rest is created in the Dedicated instance and no standard Key Protect instance is created.

A Dedicated instance holds up to five keystores. To create the keystore in an existing, initialised instance, pass its GUID and the key directory written when it was created:

```hcl
create_vault_seal_keystore          = true
key_protect_dedicated_instance_guid = "<key_protect_dedicated_instance_guid>"
key_protect_dedicated_key_directory = "</path/to/the/instance's/key/directory>"
```

A Dedicated instance has a minimum of two crypto units, each billed by the hour. At the December 2026 list price in `eu-gb` that is about GBP 2,350 a month; check the IBM Cloud catalog for current pricing.

`terraform destroy` removes this deployment's keystore and its users, and then the instance if this deployment created it. The key files and `auth.json`, which holds the signature key passphrase, stay in `key_protect_dedicated_key_directory`; restrict access to it, and remove them once the destroy has completed, before the directory is used for another instance.

The `ibmcloud` CLI takes the signature key passphrase, the key share passphrase and each keystore user's first password as command arguments only. While those commands run, the values are visible in the process list of the machine running Terraform.

If the setup action fails, Terraform does not run it again on the next apply. The instance exists and is billed from that point. Fix the cause, then recreate the resource whose action failed:

```shell
terraform apply -replace='module.prereqs.ibm_resource_instance.key_protect_dedicated[0]'   # crypto unit initialisation failed
terraform apply -replace='module.prereqs.terraform_data.vault_seal_keystore[0]'           # keystore creation failed
```

Outputs for the Vault module: `vault_seal_keystore_id`, `vault_seal_pkcs11_endpoint`, `vault_seal_pin_secret_crn`, `vault_seal_api_key_secret_crn` and `vault_secret_group_id`, the secret group the Vault nodes are given read access to.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.16 |
| <a name="requirement_ibm"></a> [ibm](#requirement\_ibm) | >= 2.12.0 |
| <a name="requirement_local"></a> [local](#requirement\_local) | >= 2.8.0 |
| <a name="requirement_random"></a> [random](#requirement\_random) | >= 3.4.3 |
| <a name="requirement_tls"></a> [tls](#requirement\_tls) | >= 4.0.0 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_ibm"></a> [ibm](#provider\_ibm) | >= 2.12.0 |
| <a name="provider_local"></a> [local](#provider\_local) | >= 2.8.0 |
| <a name="provider_random"></a> [random](#provider\_random) | >= 3.4.3 |
| <a name="provider_terraform"></a> [terraform](#provider\_terraform) | n/a |
| <a name="provider_tls"></a> [tls](#provider\_tls) | >= 4.0.0 |

## Resources

| Name | Type |
| ---- | ---- |
| [ibm_cis.this](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/cis) | resource |
| [ibm_cis_domain.this](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/cis_domain) | resource |
| [ibm_cos_bucket.snapshot](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/cos_bucket) | resource |
| [ibm_dns_permitted_network.this](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/dns_permitted_network) | resource |
| [ibm_dns_zone.this](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/dns_zone) | resource |
| [ibm_iam_authorization_policy.block_storage_kms](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/iam_authorization_policy) | resource |
| [ibm_iam_authorization_policy.cos_kms](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/iam_authorization_policy) | resource |
| [ibm_iam_authorization_policy.databases_kms](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/iam_authorization_policy) | resource |
| [ibm_iam_authorization_policy.secrets_manager_cis](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/iam_authorization_policy) | resource |
| [ibm_iam_authorization_policy.secrets_manager_kms](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/iam_authorization_policy) | resource |
| [ibm_iam_service_api_key.vault_seal](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/iam_service_api_key) | resource |
| [ibm_iam_service_id.vault_seal](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/iam_service_id) | resource |
| [ibm_iam_service_policy.vault_seal](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/iam_service_policy) | resource |
| [ibm_is_floating_ip.bastion](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/is_floating_ip) | resource |
| [ibm_is_instance.bastion](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/is_instance) | resource |
| [ibm_is_public_gateway.main](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/is_public_gateway) | resource |
| [ibm_is_security_group.bastion](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/is_security_group) | resource |
| [ibm_is_security_group.product](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/is_security_group) | resource |
| [ibm_is_security_group_rule.bastion_allow_egress_all](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/is_security_group_rule) | resource |
| [ibm_is_security_group_rule.bastion_allow_ingress_ssh](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/is_security_group_rule) | resource |
| [ibm_is_ssh_key.this](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/is_ssh_key) | resource |
| [ibm_is_subnet.main](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/is_subnet) | resource |
| [ibm_is_vpc.main](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/is_vpc) | resource |
| [ibm_is_vpc_address_prefix.main](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/is_vpc_address_prefix) | resource |
| [ibm_kms_key.this](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/kms_key) | resource |
| [ibm_kms_key_alias.this](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/kms_key_alias) | resource |
| [ibm_kms_key_policies.this](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/kms_key_policies) | resource |
| [ibm_resource_instance.cloud_logs](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/resource_instance) | resource |
| [ibm_resource_instance.cos](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/resource_instance) | resource |
| [ibm_resource_instance.dns_services](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/resource_instance) | resource |
| [ibm_resource_instance.key_protect](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/resource_instance) | resource |
| [ibm_resource_instance.key_protect_dedicated](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/resource_instance) | resource |
| [ibm_resource_instance.secrets_manager](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/resource_instance) | resource |
| [ibm_sm_arbitrary_secret.boundary_database_password](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/sm_arbitrary_secret) | resource |
| [ibm_sm_arbitrary_secret.boundary_database_user_password](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/sm_arbitrary_secret) | resource |
| [ibm_sm_arbitrary_secret.boundary_license](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/sm_arbitrary_secret) | resource |
| [ibm_sm_arbitrary_secret.consul_license](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/sm_arbitrary_secret) | resource |
| [ibm_sm_arbitrary_secret.nomad_gossip_encryption_key](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/sm_arbitrary_secret) | resource |
| [ibm_sm_arbitrary_secret.nomad_license](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/sm_arbitrary_secret) | resource |
| [ibm_sm_arbitrary_secret.oidc_client_secret](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/sm_arbitrary_secret) | resource |
| [ibm_sm_arbitrary_secret.tfe_database_password](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/sm_arbitrary_secret) | resource |
| [ibm_sm_arbitrary_secret.tfe_database_user_password](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/sm_arbitrary_secret) | resource |
| [ibm_sm_arbitrary_secret.tfe_encryption_password](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/sm_arbitrary_secret) | resource |
| [ibm_sm_arbitrary_secret.tfe_license](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/sm_arbitrary_secret) | resource |
| [ibm_sm_arbitrary_secret.tfe_redis_password](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/sm_arbitrary_secret) | resource |
| [ibm_sm_arbitrary_secret.vault_license](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/sm_arbitrary_secret) | resource |
| [ibm_sm_arbitrary_secret.vault_seal_api_key](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/sm_arbitrary_secret) | resource |
| [ibm_sm_arbitrary_secret.vault_seal_pin](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/sm_arbitrary_secret) | resource |
| [ibm_sm_imported_certificate.boundary_tls](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/sm_imported_certificate) | resource |
| [ibm_sm_imported_certificate.consul_tls](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/sm_imported_certificate) | resource |
| [ibm_sm_imported_certificate.nomad_tls](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/sm_imported_certificate) | resource |
| [ibm_sm_imported_certificate.tfe_tls](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/sm_imported_certificate) | resource |
| [ibm_sm_imported_certificate.vault_tls](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/sm_imported_certificate) | resource |
| [ibm_sm_public_certificate.boundary_tls](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/sm_public_certificate) | resource |
| [ibm_sm_public_certificate.tfe_tls](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/sm_public_certificate) | resource |
| [ibm_sm_public_certificate.vault_tls](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/sm_public_certificate) | resource |
| [ibm_sm_public_certificate_configuration_ca_lets_encrypt.this](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/sm_public_certificate_configuration_ca_lets_encrypt) | resource |
| [ibm_sm_public_certificate_configuration_dns_cis.this](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/sm_public_certificate_configuration_dns_cis) | resource |
| [ibm_sm_secret_group.boundary](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/sm_secret_group) | resource |
| [ibm_sm_secret_group.boundary_worker](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/sm_secret_group) | resource |
| [ibm_sm_secret_group.consul](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/sm_secret_group) | resource |
| [ibm_sm_secret_group.nomad](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/sm_secret_group) | resource |
| [ibm_sm_secret_group.oidc](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/sm_secret_group) | resource |
| [ibm_sm_secret_group.tfe](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/sm_secret_group) | resource |
| [ibm_sm_secret_group.tfe_operator](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/sm_secret_group) | resource |
| [ibm_sm_secret_group.vault](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/resources/sm_secret_group) | resource |
| [local_file.product_tfvars](https://registry.terraform.io/providers/hashicorp/local/latest/docs/resources/file) | resource |
| [local_file.tls_ca_bundle](https://registry.terraform.io/providers/hashicorp/local/latest/docs/resources/file) | resource |
| [local_file.tls_cert](https://registry.terraform.io/providers/hashicorp/local/latest/docs/resources/file) | resource |
| [local_file.tls_fullchain](https://registry.terraform.io/providers/hashicorp/local/latest/docs/resources/file) | resource |
| [local_sensitive_file.tls_privkey](https://registry.terraform.io/providers/hashicorp/local/latest/docs/resources/sensitive_file) | resource |
| [random_password.boundary_database](https://registry.terraform.io/providers/hashicorp/random/latest/docs/resources/password) | resource |
| [random_password.key_protect_dedicated](https://registry.terraform.io/providers/hashicorp/random/latest/docs/resources/password) | resource |
| [random_password.tfe_database](https://registry.terraform.io/providers/hashicorp/random/latest/docs/resources/password) | resource |
| [random_password.tfe_encryption](https://registry.terraform.io/providers/hashicorp/random/latest/docs/resources/password) | resource |
| [random_password.tfe_redis](https://registry.terraform.io/providers/hashicorp/random/latest/docs/resources/password) | resource |
| [random_password.vault_seal_keystore](https://registry.terraform.io/providers/hashicorp/random/latest/docs/resources/password) | resource |
| [terraform_data.vault_seal_keystore](https://registry.terraform.io/providers/hashicorp/terraform/latest/docs/resources/data) | resource |
| [tls_cert_request.server](https://registry.terraform.io/providers/hashicorp/tls/latest/docs/resources/cert_request) | resource |
| [tls_locally_signed_cert.server](https://registry.terraform.io/providers/hashicorp/tls/latest/docs/resources/locally_signed_cert) | resource |
| [tls_private_key.nomad_ca](https://registry.terraform.io/providers/hashicorp/tls/latest/docs/resources/private_key) | resource |
| [tls_private_key.server](https://registry.terraform.io/providers/hashicorp/tls/latest/docs/resources/private_key) | resource |
| [tls_self_signed_cert.nomad_ca](https://registry.terraform.io/providers/hashicorp/tls/latest/docs/resources/self_signed_cert) | resource |
| [ibm_is_images.stock](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/data-sources/is_images) | data source |
| [ibm_is_subnet.bastion](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/data-sources/is_subnet) | data source |
| [ibm_is_vpc.dns](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/data-sources/is_vpc) | data source |
| [ibm_is_zones.this](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/data-sources/is_zones) | data source |
| [ibm_resource_instance.key_protect_dedicated](https://registry.terraform.io/providers/IBM-Cloud/ibm/latest/docs/data-sources/resource_instance) | data source |
| [local_command.vault_seal_keystore](https://registry.terraform.io/providers/hashicorp/local/latest/docs/data-sources/command) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_friendly_name_prefix"></a> [friendly\_name\_prefix](#input\_friendly\_name\_prefix) | Friendly name prefix used for naming IBM Cloud resources. | `string` | n/a | yes |
| <a name="input_region"></a> [region](#input\_region) | IBM Cloud region to create resources in. | `string` | n/a | yes |
| <a name="input_resource_group_id"></a> [resource\_group\_id](#input\_resource\_group\_id) | ID of the resource group to create resources in. | `string` | n/a | yes |
| <a name="input_bastion_cidr_allow_ingress_ssh"></a> [bastion\_cidr\_allow\_ingress\_ssh](#input\_bastion\_cidr\_allow\_ingress\_ssh) | List of source CIDR ranges to allow inbound to bastion on port 22 (SSH). | `list(string)` | `[]` | no |
| <a name="input_bastion_image_id"></a> [bastion\_image\_id](#input\_bastion\_image\_id) | Custom image ID for the bastion instance. Defaults to the stock image for `vsi_host_distribution`. | `string` | `null` | no |
| <a name="input_bastion_profile"></a> [bastion\_profile](#input\_bastion\_profile) | Instance profile for the bastion instance. | `string` | `"nxf-2x1"` | no |
| <a name="input_bastion_ssh_key_ids"></a> [bastion\_ssh\_key\_ids](#input\_bastion\_ssh\_key\_ids) | List of existing VPC SSH key IDs for the bastion instance. Defaults to the SSH key this module creates. | `list(string)` | `null` | no |
| <a name="input_bastion_subnet_id"></a> [bastion\_subnet\_id](#input\_bastion\_subnet\_id) | ID of subnet to create the bastion instance in. Defaults to the first subnet this module creates. | `string` | `null` | no |
| <a name="input_boundary_database_password_secret_name"></a> [boundary\_database\_password\_secret\_name](#input\_boundary\_database\_password\_secret\_name) | Name of Secrets Manager secret for Boundary database admin password. | `string` | `"boundary-database-password"` | no |
| <a name="input_boundary_database_password_secret_value"></a> [boundary\_database\_password\_secret\_value](#input\_boundary\_database\_password\_secret\_value) | Value of Boundary database admin password to create as Secrets Manager secret. When `null`, a password is generated with the other Boundary secrets. | `string` | `null` | no |
| <a name="input_boundary_database_user_password_secret_name"></a> [boundary\_database\_user\_password\_secret\_name](#input\_boundary\_database\_user\_password\_secret\_name) | Name of Secrets Manager secret for the generated password of the database user the Boundary controllers connect as. | `string` | `"boundary-database-user-password"` | no |
| <a name="input_boundary_license_secret_name"></a> [boundary\_license\_secret\_name](#input\_boundary\_license\_secret\_name) | Name of Secrets Manager secret for Boundary license. | `string` | `"boundary-license"` | no |
| <a name="input_boundary_license_secret_value"></a> [boundary\_license\_secret\_value](#input\_boundary\_license\_secret\_value) | Raw contents of the Boundary license file to create as Secrets Manager secret. | `string` | `null` | no |
| <a name="input_boundary_tls_ca_bundle_pem"></a> [boundary\_tls\_ca\_bundle\_pem](#input\_boundary\_tls\_ca\_bundle\_pem) | Boundary TLS CA bundle in PEM format, stored with the Boundary TLS certificate. | `string` | `null` | no |
| <a name="input_boundary_tls_cert_pem"></a> [boundary\_tls\_cert\_pem](#input\_boundary\_tls\_cert\_pem) | Boundary TLS certificate in PEM format to create as Secrets Manager imported certificate. | `string` | `null` | no |
| <a name="input_boundary_tls_privkey_pem"></a> [boundary\_tls\_privkey\_pem](#input\_boundary\_tls\_privkey\_pem) | Boundary TLS private key in PEM format, stored with the Boundary TLS certificate. | `string` | `null` | no |
| <a name="input_boundary_tls_public_cert_common_name"></a> [boundary\_tls\_public\_cert\_common\_name](#input\_boundary\_tls\_public\_cert\_common\_name) | Fully qualified domain name to order a Boundary TLS certificate for from a public certificate authority, in place of `boundary_tls_cert_pem`. The name must be in the Cloud Internet Services domain, and the Secrets Manager instance must be configured for public certificates. | `string` | `null` | no |
| <a name="input_boundary_tls_secret_name"></a> [boundary\_tls\_secret\_name](#input\_boundary\_tls\_secret\_name) | Name of Secrets Manager imported certificate secret for Boundary TLS. | `string` | `"boundary-tls"` | no |
| <a name="input_cis_domain_name"></a> [cis\_domain\_name](#input\_cis\_domain\_name) | Name of the Cloud Internet Services domain to create, a registered domain or a subdomain delegated to it. Required if `create_cis_domain` is `true`. | `string` | `null` | no |
| <a name="input_cis_instance_crn"></a> [cis\_instance\_crn](#input\_cis\_instance\_crn) | CRN of existing Cloud Internet Services instance, for the domain and for validating public certificates. When `null`, an instance is created when `create_cis_domain` is `true`. The name servers of a domain belong to its instance. | `string` | `null` | no |
| <a name="input_cis_plan"></a> [cis\_plan](#input\_cis\_plan) | Plan of the Cloud Internet Services instance. | `string` | `"standard-next"` | no |
| <a name="input_cloud_logs_instance_crn"></a> [cloud\_logs\_instance\_crn](#input\_cloud\_logs\_instance\_crn) | CRN of existing IBM Cloud Logs instance for the products to send their logs to. Used when `create_cloud_logs_instance` is `false`. | `string` | `null` | no |
| <a name="input_cloud_logs_instance_name"></a> [cloud\_logs\_instance\_name](#input\_cloud\_logs\_instance\_name) | Name of Cloud Logs instance for log forwarding destination. | `string` | `"logs"` | no |
| <a name="input_cloud_logs_retention_days"></a> [cloud\_logs\_retention\_days](#input\_cloud\_logs\_retention\_days) | Number of days to retain logs within the Cloud Logs instance. | `number` | `30` | no |
| <a name="input_common_tags"></a> [common\_tags](#input\_common\_tags) | List of common tags for all taggable IBM Cloud resources. IBM Cloud stores tags in lowercase. | `list(string)` | `[]` | no |
| <a name="input_consul_license_secret_name"></a> [consul\_license\_secret\_name](#input\_consul\_license\_secret\_name) | Name of Secrets Manager secret for Consul license. | `string` | `"consul-license"` | no |
| <a name="input_consul_license_secret_value"></a> [consul\_license\_secret\_value](#input\_consul\_license\_secret\_value) | Raw contents of the Consul license file to create as Secrets Manager secret. | `string` | `null` | no |
| <a name="input_consul_tls_ca_bundle_pem"></a> [consul\_tls\_ca\_bundle\_pem](#input\_consul\_tls\_ca\_bundle\_pem) | Consul TLS CA bundle in PEM format, stored with the Consul TLS certificate. | `string` | `null` | no |
| <a name="input_consul_tls_cert_pem"></a> [consul\_tls\_cert\_pem](#input\_consul\_tls\_cert\_pem) | Consul TLS certificate in PEM format to create as Secrets Manager imported certificate. | `string` | `null` | no |
| <a name="input_consul_tls_privkey_pem"></a> [consul\_tls\_privkey\_pem](#input\_consul\_tls\_privkey\_pem) | Consul TLS private key in PEM format, stored with the Consul TLS certificate. | `string` | `null` | no |
| <a name="input_consul_tls_secret_name"></a> [consul\_tls\_secret\_name](#input\_consul\_tls\_secret\_name) | Name of Secrets Manager imported certificate secret for Consul TLS. | `string` | `"consul-tls"` | no |
| <a name="input_cos_instance_id"></a> [cos\_instance\_id](#input\_cos\_instance\_id) | CRN of existing Object Storage instance to create the snapshot bucket in. When `null`, an Object Storage instance is created. When `create_kms_key` is `true`, an existing instance must already be authorized to use the Key Protect instance. | `string` | `null` | no |
| <a name="input_create_bastion"></a> [create\_bastion](#input\_create\_bastion) | Boolean to create a bastion virtual server instance. | `bool` | `false` | no |
| <a name="input_create_cis_domain"></a> [create\_cis\_domain](#input\_create\_cis\_domain) | Boolean to create a Cloud Internet Services domain for the public names of the products. The domain is pending until its name servers, in the `cis_name_servers` output, are set at the registrar or delegated from the parent domain. | `bool` | `false` | no |
| <a name="input_create_cloud_logs_instance"></a> [create\_cloud\_logs\_instance](#input\_create\_cloud\_logs\_instance) | Boolean to create a Cloud Logs instance to be used as a log forwarding destination. | `bool` | `false` | no |
| <a name="input_create_dns_zone"></a> [create\_dns\_zone](#input\_create\_dns\_zone) | Boolean to create a DNS Services instance and a private zone for the private names of the products, resolvable only in the VPC. A private zone hides a public domain of the same name from the VPC: a name that must resolve there, such as a public Boundary name, needs a record in the private zone too. | `bool` | `false` | no |
| <a name="input_create_kms_key"></a> [create\_kms\_key](#input\_create\_kms\_key) | Boolean to create a Key Protect root key. | `bool` | `false` | no |
| <a name="input_create_nomad_tls_self_signed"></a> [create\_nomad\_tls\_self\_signed](#input\_create\_nomad\_tls\_self\_signed) | Boolean to create Nomad TLS certificates. | `bool` | `false` | no |
| <a name="input_create_public_certificate_configuration"></a> [create\_public\_certificate\_configuration](#input\_create\_public\_certificate\_configuration) | Boolean to configure the Secrets Manager instance to order public certificates from Let's Encrypt, validated through Cloud Internet Services. Configure each Secrets Manager instance once. | `bool` | `false` | no |
| <a name="input_create_public_gateways"></a> [create\_public\_gateways](#input\_create\_public\_gateways) | Boolean to create a public gateway in each zone that has a subnet and attach it to the subnets of that zone, for outbound internet access. A VPC has one public gateway a zone: in an existing VPC, no zone used may already have one. | `bool` | `true` | no |
| <a name="input_create_snapshot_bucket"></a> [create\_snapshot\_bucket](#input\_create\_snapshot\_bucket) | Boolean to create an Object Storage bucket for snapshots. | `bool` | `false` | no |
| <a name="input_create_ssh_key"></a> [create\_ssh\_key](#input\_create\_ssh\_key) | Boolean to create a VPC SSH key. | `bool` | `false` | no |
| <a name="input_create_vault_seal_keystore"></a> [create\_vault\_seal\_keystore](#input\_create\_vault\_seal\_keystore) | Boolean to create a PKCS #11 keystore for the Vault seal on a Key Protect Dedicated instance. Requires the `ibmcloud` CLI with the `key-protect` plug-in, `bash`, `jq` and `script` where Terraform runs. | `bool` | `false` | no |
| <a name="input_create_vpc"></a> [create\_vpc](#input\_create\_vpc) | Boolean to create a VPC. | `bool` | `false` | no |
| <a name="input_dns_zone_name"></a> [dns\_zone\_name](#input\_dns\_zone\_name) | Name of the private zone to create. Required if `create_dns_zone` is `true`. | `string` | `null` | no |
| <a name="input_key_protect_dedicated_crypto_units"></a> [key\_protect\_dedicated\_crypto\_units](#input\_key\_protect\_dedicated\_crypto\_units) | Number of crypto units for the Key Protect Dedicated instance. Cannot be changed after creation. | `number` | `2` | no |
| <a name="input_key_protect_dedicated_instance_guid"></a> [key\_protect\_dedicated\_instance\_guid](#input\_key\_protect\_dedicated\_instance\_guid) | GUID of existing, initialised Key Protect Dedicated instance to create the Vault seal keystore in. When `null`, a Key Protect Dedicated instance is created. For an existing instance, `key_protect_dedicated_key_directory` must hold the key files written when that instance was created. | `string` | `null` | no |
| <a name="input_key_protect_dedicated_key_directory"></a> [key\_protect\_dedicated\_key\_directory](#input\_key\_protect\_dedicated\_key\_directory) | Path of a directory that persists between runs, where the administrator signature key and master key share files of the Key Protect Dedicated instance are written, or were written when an existing instance was created. Losing these files loses control of the crypto units. | `string` | `null` | no |
| <a name="input_key_protect_instance_guid"></a> [key\_protect\_instance\_guid](#input\_key\_protect\_instance\_guid) | GUID of existing Key Protect instance to create the root key in. When `null`, a Key Protect instance is created, unless `create_vault_seal_keystore` is `true`: the root key is then created in the Key Protect Dedicated instance. An existing instance must already be authorized for VPC block storage. | `string` | `null` | no |
| <a name="input_kms_authorize_block_storage"></a> [kms\_authorize\_block\_storage](#input\_kms\_authorize\_block\_storage) | Boolean to authorize VPC block storage to use the Key Protect instance this module creates, so that volumes can be encrypted with the root key. An existing instance must already be authorized. | `bool` | `true` | no |
| <a name="input_kms_authorize_databases"></a> [kms\_authorize\_databases](#input\_kms\_authorize\_databases) | Boolean to authorize Databases for PostgreSQL deployments in the resource group to use the Key Protect instance this module creates, so that a product's database can be encrypted with the root key. An existing instance must already be authorized. | `bool` | `true` | no |
| <a name="input_kms_key_alias"></a> [kms\_key\_alias](#input\_kms\_key\_alias) | Alias for Key Protect root key. | `string` | `null` | no |
| <a name="input_kms_key_force_delete"></a> [kms\_key\_force\_delete](#input\_kms\_key\_force\_delete) | Boolean to delete the root key even when resources are still registered against it. A deleted Secrets Manager instance stays registered for the seven days IBM Cloud keeps it in reclamation, so `false` blocks `terraform destroy` until the reclamation is finalised. | `bool` | `true` | no |
| <a name="input_kms_key_name"></a> [kms\_key\_name](#input\_kms\_key\_name) | Name of Key Protect root key. | `string` | `"root-key"` | no |
| <a name="input_kms_key_rotation_interval_month"></a> [kms\_key\_rotation\_interval\_month](#input\_kms\_key\_rotation\_interval\_month) | Interval in months at which Key Protect rotates the root key. Must be between 1 and 12. Once set, a rotation policy cannot be removed with Terraform. | `number` | `null` | no |
| <a name="input_lets_encrypt_environment"></a> [lets\_encrypt\_environment](#input\_lets\_encrypt\_environment) | Let's Encrypt environment the account in `lets_encrypt_private_key` is registered in. Certificates from `staging` are not trusted by clients, or by a product's nodes of each other: use it to test issuance, not to run a stack. | `string` | `"production"` | no |
| <a name="input_lets_encrypt_private_key"></a> [lets\_encrypt\_private\_key](#input\_lets\_encrypt\_private\_key) | Private key of a registered Let's Encrypt account, in PEM format. Required if `create_public_certificate_configuration` is `true`. | `string` | `null` | no |
| <a name="input_nomad_fqdn"></a> [nomad\_fqdn](#input\_nomad\_fqdn) | Fully qualified domain name (FQDN) of the Nomad environment. | `string` | `null` | no |
| <a name="input_nomad_gossip_encryption_key_secret_name"></a> [nomad\_gossip\_encryption\_key\_secret\_name](#input\_nomad\_gossip\_encryption\_key\_secret\_name) | Name of Secrets Manager secret for Nomad gossip encryption key. | `string` | `"nomad-gossip"` | no |
| <a name="input_nomad_gossip_encryption_key_secret_value"></a> [nomad\_gossip\_encryption\_key\_secret\_value](#input\_nomad\_gossip\_encryption\_key\_secret\_value) | Value of Nomad gossip encryption key to create as Secrets Manager secret. | `string` | `null` | no |
| <a name="input_nomad_license_secret_name"></a> [nomad\_license\_secret\_name](#input\_nomad\_license\_secret\_name) | Name of Secrets Manager secret for Nomad license. | `string` | `"nomad-license"` | no |
| <a name="input_nomad_license_secret_value"></a> [nomad\_license\_secret\_value](#input\_nomad\_license\_secret\_value) | Raw contents of the Nomad license file to create as Secrets Manager secret. | `string` | `null` | no |
| <a name="input_nomad_region"></a> [nomad\_region](#input\_nomad\_region) | The configured Nomad region. This can match the IBM Cloud region resources are deployed in or could be different. | `string` | `null` | no |
| <a name="input_nomad_tls_secret_name"></a> [nomad\_tls\_secret\_name](#input\_nomad\_tls\_secret\_name) | Name of Secrets Manager imported certificate secret for Nomad TLS. Created when `create_nomad_tls_self_signed` is `true`. | `string` | `"nomad-tls"` | no |
| <a name="input_oidc_client_secret_value"></a> [oidc\_client\_secret\_value](#input\_oidc\_client\_secret\_value) | Client secret registered with the OIDC identity provider that Boundary and Vault sign users in through. Stored in a secret group no instance reads; its CRN is the `oidc_client_secret_crn` output. When `null`, nothing is created. | `string` | `null` | no |
| <a name="input_public_certificate_ca_configuration_name"></a> [public\_certificate\_ca\_configuration\_name](#input\_public\_certificate\_ca\_configuration\_name) | Name of the Secrets Manager certificate authority configuration that public certificates are ordered with. Created when `create_public_certificate_configuration` is `true`; otherwise it must exist in the Secrets Manager instance. | `string` | `"lets-encrypt"` | no |
| <a name="input_public_certificate_dns_configuration_name"></a> [public\_certificate\_dns\_configuration\_name](#input\_public\_certificate\_dns\_configuration\_name) | Name of the Secrets Manager DNS provider configuration that public certificates are validated with. Created when `create_public_certificate_configuration` is `true`; otherwise it must exist in the Secrets Manager instance. | `string` | `"cloud-internet-services"` | no |
| <a name="input_public_gateway_ids"></a> [public\_gateway\_ids](#input\_public\_gateway\_ids) | List of existing public gateway IDs to attach the subnets to, one for every zone that has a subnet, in zone order. When set, no public gateway is created. | `list(string)` | `[]` | no |
| <a name="input_secrets_manager_instance_guid"></a> [secrets\_manager\_instance\_guid](#input\_secrets\_manager\_instance\_guid) | GUID of existing Secrets Manager instance to create secrets in. Must be in `region`. When `null`, a Secrets Manager instance is created when any secret value is set. | `string` | `null` | no |
| <a name="input_secrets_manager_plan"></a> [secrets\_manager\_plan](#input\_secrets\_manager\_plan) | Plan of the Secrets Manager instance. An account can have one `trial` instance. | `string` | `"standard"` | no |
| <a name="input_secrets_manager_service_endpoints"></a> [secrets\_manager\_service\_endpoints](#input\_secrets\_manager\_service\_endpoints) | Service endpoints of the Secrets Manager instance. `private` is not reachable from outside IBM Cloud, where Terraform usually runs. | `string` | `"public-and-private"` | no |
| <a name="input_ssh_key_name"></a> [ssh\_key\_name](#input\_ssh\_key\_name) | Name of VPC SSH key. | `string` | `"ssh-key"` | no |
| <a name="input_ssh_public_key"></a> [ssh\_public\_key](#input\_ssh\_public\_key) | Public key material for VPC SSH key. | `string` | `null` | no |
| <a name="input_subnet_cidrs"></a> [subnet\_cidrs](#input\_subnet\_cidrs) | List of subnet CIDR ranges to create in VPC. Subnets are placed in zones in order, and each must be within the address prefix of its zone. In an existing VPC, each must also be clear of its existing subnets. | `list(string)` | `[]` | no |
| <a name="input_tfe_database_password_secret_name"></a> [tfe\_database\_password\_secret\_name](#input\_tfe\_database\_password\_secret\_name) | Name of Secrets Manager secret for TFE database password. | `string` | `"tfe-database-password"` | no |
| <a name="input_tfe_database_password_secret_value"></a> [tfe\_database\_password\_secret\_value](#input\_tfe\_database\_password\_secret\_value) | Value of TFE database password to create as Secrets Manager secret. | `string` | `null` | no |
| <a name="input_tfe_database_user_password_secret_name"></a> [tfe\_database\_user\_password\_secret\_name](#input\_tfe\_database\_user\_password\_secret\_name) | Name of Secrets Manager secret for TFE database user password. | `string` | `"tfe-database-user-password"` | no |
| <a name="input_tfe_database_user_password_secret_value"></a> [tfe\_database\_user\_password\_secret\_value](#input\_tfe\_database\_user\_password\_secret\_value) | Value of TFE database user password to create as Secrets Manager secret. | `string` | `null` | no |
| <a name="input_tfe_encryption_password_secret_name"></a> [tfe\_encryption\_password\_secret\_name](#input\_tfe\_encryption\_password\_secret\_name) | Name of Secrets Manager secret for TFE encryption password. | `string` | `"tfe-encryption-password"` | no |
| <a name="input_tfe_encryption_password_secret_value"></a> [tfe\_encryption\_password\_secret\_value](#input\_tfe\_encryption\_password\_secret\_value) | Value of TFE encryption password to create as Secrets Manager secret. | `string` | `null` | no |
| <a name="input_tfe_license_secret_name"></a> [tfe\_license\_secret\_name](#input\_tfe\_license\_secret\_name) | Name of Secrets Manager secret for TFE license. | `string` | `"tfe-license"` | no |
| <a name="input_tfe_license_secret_value"></a> [tfe\_license\_secret\_value](#input\_tfe\_license\_secret\_value) | Raw contents of the TFE license file to create as Secrets Manager secret. | `string` | `null` | no |
| <a name="input_tfe_redis_password_secret_name"></a> [tfe\_redis\_password\_secret\_name](#input\_tfe\_redis\_password\_secret\_name) | Name of Secrets Manager secret for TFE Redis password. | `string` | `"tfe-redis-password"` | no |
| <a name="input_tfe_redis_password_secret_value"></a> [tfe\_redis\_password\_secret\_value](#input\_tfe\_redis\_password\_secret\_value) | Value of TFE Redis password to create as Secrets Manager secret. | `string` | `null` | no |
| <a name="input_tfe_tls_ca_bundle_pem"></a> [tfe\_tls\_ca\_bundle\_pem](#input\_tfe\_tls\_ca\_bundle\_pem) | TFE TLS CA bundle in PEM format, stored with the TFE TLS certificate. | `string` | `null` | no |
| <a name="input_tfe_tls_cert_pem"></a> [tfe\_tls\_cert\_pem](#input\_tfe\_tls\_cert\_pem) | TFE TLS certificate in PEM format to create as Secrets Manager imported certificate. | `string` | `null` | no |
| <a name="input_tfe_tls_privkey_pem"></a> [tfe\_tls\_privkey\_pem](#input\_tfe\_tls\_privkey\_pem) | TFE TLS private key in PEM format, stored with the TFE TLS certificate. | `string` | `null` | no |
| <a name="input_tfe_tls_public_cert_common_name"></a> [tfe\_tls\_public\_cert\_common\_name](#input\_tfe\_tls\_public\_cert\_common\_name) | Fully qualified domain name to order a TFE TLS certificate for from a public certificate authority, in place of `tfe_tls_cert_pem`. The name must be in the Cloud Internet Services domain, and the Secrets Manager instance must be configured for public certificates. | `string` | `null` | no |
| <a name="input_tfe_tls_secret_name"></a> [tfe\_tls\_secret\_name](#input\_tfe\_tls\_secret\_name) | Name of Secrets Manager imported certificate secret for TFE TLS. | `string` | `"tfe-tls"` | no |
| <a name="input_tfvars_output_directory"></a> [tfvars\_output\_directory](#input\_tfvars\_output\_directory) | Path of an existing directory to write one `<product>.auto.tfvars` file a product into, holding the inputs of that product's module that this module creates. When `null`, no file is written. | `string` | `null` | no |
| <a name="input_vault_license_secret_name"></a> [vault\_license\_secret\_name](#input\_vault\_license\_secret\_name) | Name of Secrets Manager secret for Vault license. | `string` | `"vault-license"` | no |
| <a name="input_vault_license_secret_value"></a> [vault\_license\_secret\_value](#input\_vault\_license\_secret\_value) | Raw contents of the Vault license file to create as Secrets Manager secret. | `string` | `null` | no |
| <a name="input_vault_seal_api_key_secret_name"></a> [vault\_seal\_api\_key\_secret\_name](#input\_vault\_seal\_api\_key\_secret\_name) | Name of Secrets Manager secret for the API key of the Vault seal service ID. | `string` | `"vault-seal-api-key"` | no |
| <a name="input_vault_seal_pin_secret_name"></a> [vault\_seal\_pin\_secret\_name](#input\_vault\_seal\_pin\_secret\_name) | Name of Secrets Manager secret for the PIN of the Vault seal keystore user. | `string` | `"vault-seal-pin"` | no |
| <a name="input_vault_tls_ca_bundle_pem"></a> [vault\_tls\_ca\_bundle\_pem](#input\_vault\_tls\_ca\_bundle\_pem) | Vault TLS CA bundle in PEM format, stored with the Vault TLS certificate. | `string` | `null` | no |
| <a name="input_vault_tls_cert_pem"></a> [vault\_tls\_cert\_pem](#input\_vault\_tls\_cert\_pem) | Vault TLS certificate in PEM format to create as Secrets Manager imported certificate. | `string` | `null` | no |
| <a name="input_vault_tls_privkey_pem"></a> [vault\_tls\_privkey\_pem](#input\_vault\_tls\_privkey\_pem) | Vault TLS private key in PEM format, stored with the Vault TLS certificate. | `string` | `null` | no |
| <a name="input_vault_tls_public_cert_common_name"></a> [vault\_tls\_public\_cert\_common\_name](#input\_vault\_tls\_public\_cert\_common\_name) | Fully qualified domain name to order a Vault TLS certificate for from a public certificate authority, in place of `vault_tls_cert_pem`. The name must be in the Cloud Internet Services domain, and the Secrets Manager instance must be configured for public certificates. | `string` | `null` | no |
| <a name="input_vault_tls_secret_name"></a> [vault\_tls\_secret\_name](#input\_vault\_tls\_secret\_name) | Name of Secrets Manager imported certificate secret for Vault TLS. | `string` | `"vault-tls"` | no |
| <a name="input_vpc_address_prefix_cidrs"></a> [vpc\_address\_prefix\_cidrs](#input\_vpc\_address\_prefix\_cidrs) | List of address prefix CIDR ranges to create in VPC, one per zone, in zone order. | `list(string)` | `[]` | no |
| <a name="input_vpc_id"></a> [vpc\_id](#input\_vpc\_id) | ID of existing VPC to create the subnets, public gateways and bastion in when `create_vpc` is `false`. Its address prefixes and existing subnets are left as they are. | `string` | `null` | no |
| <a name="input_vpc_name"></a> [vpc\_name](#input\_vpc\_name) | Name of VPC. | `string` | `"vpc"` | no |
| <a name="input_vsi_host_distribution"></a> [vsi\_host\_distribution](#input\_vsi\_host\_distribution) | Base distribution to use when resolving the module's shared virtual server image output. Valid values are `rhel` and `ubuntu`. | `string` | `"rhel"` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_bastion_private_ip"></a> [bastion\_private\_ip](#output\_bastion\_private\_ip) | Private IP of bastion instance. |
| <a name="output_bastion_public_ip"></a> [bastion\_public\_ip](#output\_bastion\_public\_ip) | Floating IP of bastion instance. |
| <a name="output_bastion_security_group_id"></a> [bastion\_security\_group\_id](#output\_bastion\_security\_group\_id) | Security group ID of bastion instance. |
| <a name="output_boundary_database_password_secret_crn"></a> [boundary\_database\_password\_secret\_crn](#output\_boundary\_database\_password\_secret\_crn) | CRN of Boundary database admin password Secrets Manager secret. |
| <a name="output_boundary_database_user_password_secret_crn"></a> [boundary\_database\_user\_password\_secret\_crn](#output\_boundary\_database\_user\_password\_secret\_crn) | CRN of the Secrets Manager secret that holds the password of the database user the Boundary controllers connect as. |
| <a name="output_boundary_license_secret_crn"></a> [boundary\_license\_secret\_crn](#output\_boundary\_license\_secret\_crn) | CRN of Boundary license Secrets Manager secret. |
| <a name="output_boundary_secret_group_id"></a> [boundary\_secret\_group\_id](#output\_boundary\_secret\_group\_id) | ID of the Secrets Manager secret group that holds the Boundary secrets, for scoping the Boundary controllers' access. |
| <a name="output_boundary_tls_secret_crn"></a> [boundary\_tls\_secret\_crn](#output\_boundary\_tls\_secret\_crn) | CRN of Boundary TLS Secrets Manager certificate secret. |
| <a name="output_boundary_worker_secret_group_id"></a> [boundary\_worker\_secret\_group\_id](#output\_boundary\_worker\_secret\_group\_id) | ID of the Secrets Manager secret group for the Boundary workers' secrets: the controller module's `sm_boundary_worker_secret_group_id` and the worker module's `sm_worker_secret_group_id`. |
| <a name="output_cis_domain_id"></a> [cis\_domain\_id](#output\_cis\_domain\_id) | ID of the Cloud Internet Services domain. |
| <a name="output_cis_instance_crn"></a> [cis\_instance\_crn](#output\_cis\_instance\_crn) | CRN of the Cloud Internet Services instance. |
| <a name="output_cis_name_servers"></a> [cis\_name\_servers](#output\_cis\_name\_servers) | Name servers of the Cloud Internet Services domain, to set at the registrar or delegate to from the parent domain. |
| <a name="output_cloud_logs_instance_crn"></a> [cloud\_logs\_instance\_crn](#output\_cloud\_logs\_instance\_crn) | CRN of the Cloud Logs instance. |
| <a name="output_cloud_logs_instance_guid"></a> [cloud\_logs\_instance\_guid](#output\_cloud\_logs\_instance\_guid) | GUID of the Cloud Logs instance. |
| <a name="output_consul_license_secret_crn"></a> [consul\_license\_secret\_crn](#output\_consul\_license\_secret\_crn) | CRN of Consul license Secrets Manager secret. |
| <a name="output_consul_tls_secret_crn"></a> [consul\_tls\_secret\_crn](#output\_consul\_tls\_secret\_crn) | CRN of Consul TLS Secrets Manager imported certificate secret. |
| <a name="output_cos_instance_id"></a> [cos\_instance\_id](#output\_cos\_instance\_id) | CRN of the Object Storage instance holding the snapshot bucket. |
| <a name="output_dns_services_instance_guid"></a> [dns\_services\_instance\_guid](#output\_dns\_services\_instance\_guid) | GUID of the DNS Services instance. |
| <a name="output_dns_zone_id"></a> [dns\_zone\_id](#output\_dns\_zone\_id) | ID of the private zone. |
| <a name="output_key_protect_dedicated_instance_guid"></a> [key\_protect\_dedicated\_instance\_guid](#output\_key\_protect\_dedicated\_instance\_guid) | GUID of the Key Protect Dedicated instance holding the Vault seal keystore. |
| <a name="output_key_protect_instance_guid"></a> [key\_protect\_instance\_guid](#output\_key\_protect\_instance\_guid) | GUID of the Key Protect instance holding the root key. |
| <a name="output_kms_key_crn"></a> [kms\_key\_crn](#output\_kms\_key\_crn) | CRN of the Key Protect root key. |
| <a name="output_kms_key_id"></a> [kms\_key\_id](#output\_kms\_key\_id) | ID of the Key Protect root key. |
| <a name="output_nomad_gossip_encryption_key_secret_crn"></a> [nomad\_gossip\_encryption\_key\_secret\_crn](#output\_nomad\_gossip\_encryption\_key\_secret\_crn) | CRN of Nomad gossip encryption key Secrets Manager secret. |
| <a name="output_nomad_license_secret_crn"></a> [nomad\_license\_secret\_crn](#output\_nomad\_license\_secret\_crn) | CRN of Nomad license Secrets Manager secret. |
| <a name="output_nomad_tls_secret_crn"></a> [nomad\_tls\_secret\_crn](#output\_nomad\_tls\_secret\_crn) | CRN of Nomad TLS Secrets Manager imported certificate secret. |
| <a name="output_oidc_client_secret_crn"></a> [oidc\_client\_secret\_crn](#output\_oidc\_client\_secret\_crn) | CRN of the secret holding the OIDC client secret, for the bootstrap modules of Boundary and Vault. |
| <a name="output_oidc_secret_group_id"></a> [oidc\_secret\_group\_id](#output\_oidc\_secret\_group\_id) | ID of the secret group holding the OIDC client secret. |
| <a name="output_product_security_group_ids"></a> [product\_security\_group\_ids](#output\_product\_security\_group\_ids) | Map of the security groups created for the products to their IDs, keyed by role: `vault`, `vault-lb`, `boundary-controller`, `boundary-api-lb`, `boundary-ingress-worker`, `boundary-egress-worker`. Each product module adds its rules to its own. |
| <a name="output_public_gateway_addresses"></a> [public\_gateway\_addresses](#output\_public\_gateway\_addresses) | Addresses that instances in the subnets reach the internet from, when this module creates the public gateways. A public load balancer admits them for the VPC's own instances to reach it. |
| <a name="output_public_gateway_ids"></a> [public\_gateway\_ids](#output\_public\_gateway\_ids) | IDs of the public gateways the subnets are attached to, in zone order. |
| <a name="output_secrets_manager_instance_guid"></a> [secrets\_manager\_instance\_guid](#output\_secrets\_manager\_instance\_guid) | GUID of the Secrets Manager instance holding the secrets. |
| <a name="output_snapshot_bucket_crn"></a> [snapshot\_bucket\_crn](#output\_snapshot\_bucket\_crn) | CRN of the Object Storage bucket for snapshots. |
| <a name="output_snapshot_bucket_name"></a> [snapshot\_bucket\_name](#output\_snapshot\_bucket\_name) | Name of the Object Storage bucket for snapshots. |
| <a name="output_ssh_key_fingerprint"></a> [ssh\_key\_fingerprint](#output\_ssh\_key\_fingerprint) | Fingerprint of the VPC SSH key. |
| <a name="output_ssh_key_id"></a> [ssh\_key\_id](#output\_ssh\_key\_id) | ID of the VPC SSH key. |
| <a name="output_subnet_ids"></a> [subnet\_ids](#output\_subnet\_ids) | Subnet IDs, in the order of `subnet_cidrs`. |
| <a name="output_subnet_zones"></a> [subnet\_zones](#output\_subnet\_zones) | Zones of the subnets, in the order of `subnet_cidrs`. |
| <a name="output_tfe_database_password_secret_crn"></a> [tfe\_database\_password\_secret\_crn](#output\_tfe\_database\_password\_secret\_crn) | CRN of TFE database password Secrets Manager secret. |
| <a name="output_tfe_database_user_password_secret_crn"></a> [tfe\_database\_user\_password\_secret\_crn](#output\_tfe\_database\_user\_password\_secret\_crn) | CRN of TFE database user password Secrets Manager secret. |
| <a name="output_tfe_encryption_password_secret_crn"></a> [tfe\_encryption\_password\_secret\_crn](#output\_tfe\_encryption\_password\_secret\_crn) | CRN of TFE encryption password Secrets Manager secret. |
| <a name="output_tfe_license_secret_crn"></a> [tfe\_license\_secret\_crn](#output\_tfe\_license\_secret\_crn) | CRN of TFE license Secrets Manager secret. |
| <a name="output_tfe_redis_password_secret_crn"></a> [tfe\_redis\_password\_secret\_crn](#output\_tfe\_redis\_password\_secret\_crn) | CRN of TFE Redis password Secrets Manager secret. |
| <a name="output_tfe_tls_secret_crn"></a> [tfe\_tls\_secret\_crn](#output\_tfe\_tls\_secret\_crn) | CRN of TFE TLS Secrets Manager certificate secret. |
| <a name="output_vault_license_secret_crn"></a> [vault\_license\_secret\_crn](#output\_vault\_license\_secret\_crn) | CRN of Vault license Secrets Manager secret. |
| <a name="output_vault_seal_api_key_secret_crn"></a> [vault\_seal\_api\_key\_secret\_crn](#output\_vault\_seal\_api\_key\_secret\_crn) | CRN of the Secrets Manager secret holding the API key of the Vault seal service ID. |
| <a name="output_vault_seal_keystore_id"></a> [vault\_seal\_keystore\_id](#output\_vault\_seal\_keystore\_id) | ID of the PKCS #11 keystore for the Vault seal. |
| <a name="output_vault_seal_pin_secret_crn"></a> [vault\_seal\_pin\_secret\_crn](#output\_vault\_seal\_pin\_secret\_crn) | CRN of the Secrets Manager secret holding the PIN of the Vault seal keystore user. |
| <a name="output_vault_seal_pkcs11_endpoint"></a> [vault\_seal\_pkcs11\_endpoint](#output\_vault\_seal\_pkcs11\_endpoint) | Private PKCS #11 endpoint, as host and port, of the Key Protect Dedicated instance. |
| <a name="output_vault_secret_group_id"></a> [vault\_secret\_group\_id](#output\_vault\_secret\_group\_id) | ID of the Secrets Manager secret group holding the Vault secrets. |
| <a name="output_vault_tls_secret_crn"></a> [vault\_tls\_secret\_crn](#output\_vault\_tls\_secret\_crn) | CRN of Vault TLS Secrets Manager certificate secret. |
| <a name="output_vpc_id"></a> [vpc\_id](#output\_vpc\_id) | VPC ID. |
| <a name="output_vsi_image_id"></a> [vsi\_image\_id](#output\_vsi\_image\_id) | Image ID resolved for the selected `vsi_host_distribution`. |
<!-- END_TF_DOCS -->
