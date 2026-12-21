# Copyright IBM Corp. 2026
# SPDX-License-Identifier: MPL-2.0

#------------------------------------------------------------------------------
# Nomad TLS
#------------------------------------------------------------------------------
resource "tls_private_key" "nomad_ca" {
  count = var.create_nomad_tls_self_signed ? 1 : 0

  algorithm   = "ECDSA"
  ecdsa_curve = "P256"
}

resource "tls_self_signed_cert" "nomad_ca" {
  count = var.create_nomad_tls_self_signed ? 1 : 0

  private_key_pem = tls_private_key.nomad_ca[0].private_key_pem

  subject {
    common_name    = "Nomad Agent CA"
    country        = "US"
    locality       = "San Francisco"
    street_address = ["101 Second Street"]
    organization   = "HashiCorp Inc."
    postal_code    = "94105"
    province       = "CA"
  }

  validity_period_hours = 91 * 24

  allowed_uses = [
    "cert_signing",
    "digital_signature",
    "crl_signing",
  ]

  is_ca_certificate  = true
  set_subject_key_id = true
}

resource "tls_private_key" "server" {
  count = var.create_nomad_tls_self_signed ? 1 : 0

  algorithm   = "ECDSA"
  ecdsa_curve = "P256"
}

resource "tls_cert_request" "server" {
  count = var.create_nomad_tls_self_signed ? 1 : 0

  private_key_pem = tls_private_key.server[0].private_key_pem

  subject {
    common_name = "server.${var.nomad_region}.nomad"
  }

  dns_names = compact([
    "server.${var.nomad_region}.nomad",
    "client.${var.nomad_region}.nomad",
    var.nomad_fqdn,
    "localhost",
  ])

  ip_addresses = [
    "127.0.0.1"
  ]
}

resource "tls_locally_signed_cert" "server" {
  count = var.create_nomad_tls_self_signed ? 1 : 0

  cert_request_pem   = tls_cert_request.server[0].cert_request_pem
  ca_private_key_pem = tls_private_key.nomad_ca[0].private_key_pem
  ca_cert_pem        = tls_self_signed_cert.nomad_ca[0].cert_pem

  validity_period_hours = 31 * 24

  allowed_uses = [
    "key_encipherment",
    "digital_signature",
    "server_auth",
    "client_auth",
  ]

  set_subject_key_id = true
}

resource "local_file" "tls_cert" {
  count = var.create_nomad_tls_self_signed ? 1 : 0

  content  = tls_locally_signed_cert.server[0].cert_pem
  filename = "${path.cwd}/certs/cert.pem"
}

resource "local_sensitive_file" "tls_privkey" {
  count = var.create_nomad_tls_self_signed ? 1 : 0

  content  = tls_private_key.server[0].private_key_pem
  filename = "${path.cwd}/certs/privkey.pem"
}

resource "local_file" "tls_ca_bundle" {
  count = var.create_nomad_tls_self_signed ? 1 : 0

  content  = tls_self_signed_cert.nomad_ca[0].cert_pem
  filename = "${path.cwd}/certs/ca_bundle.pem"
}

resource "local_file" "tls_fullchain" {
  count = var.create_nomad_tls_self_signed ? 1 : 0

  content  = "${tls_locally_signed_cert.server[0].cert_pem}${tls_self_signed_cert.nomad_ca[0].cert_pem}"
  filename = "${path.cwd}/certs/fullchain.pem"
}
