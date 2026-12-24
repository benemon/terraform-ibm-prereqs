# Copyright IBM Corp. 2026
# SPDX-License-Identifier: MPL-2.0

#------------------------------------------------------------------------------
# OIDC Client Secret
#------------------------------------------------------------------------------
# Read by whoever configures sign-in for Boundary and Vault after they are deployed. No instance reads this
# group.
resource "ibm_sm_secret_group" "oidc" {
  count = nonsensitive(var.oidc_client_secret_value != null) ? 1 : 0

  instance_id = local.secrets_manager_instance_guid
  region      = var.region
  name        = "${var.friendly_name_prefix}-oidc"
  description = "Secrets for signing users in through the identity provider. No instance reads this group."
}

resource "ibm_sm_arbitrary_secret" "oidc_client_secret" {
  count = nonsensitive(var.oidc_client_secret_value != null) ? 1 : 0

  instance_id     = local.secrets_manager_instance_guid
  region          = var.region
  secret_group_id = ibm_sm_secret_group.oidc[0].secret_group_id
  name            = "${var.friendly_name_prefix}-oidc-client-secret"
  description     = "Client secret registered with the OIDC identity provider."
  payload         = var.oidc_client_secret_value
}
