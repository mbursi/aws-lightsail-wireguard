# main.tf

resource "tls_private_key" "ssh" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

resource "aws_lightsail_key_pair" "vpn" {
  name       = "wireguard-vpn-key"
  public_key = tls_private_key.ssh.public_key_openssh
}

resource "wireguard_asymmetric_key" "server" {}

resource "wireguard_asymmetric_key" "clients" {
  count = var.client_count
}

resource "aws_lightsail_static_ip_attachment" "vpn" {
  static_ip_name = aws_lightsail_static_ip.vpn-static-ip.id
  instance_name  = aws_lightsail_instance.vpn.id
}

resource "aws_lightsail_static_ip" "vpn-static-ip" {
  name = "vpn-static-ip"
}

# Calculate IP addresses for server and clients
locals {
  server_ipv4_address = cidrhost(var.vpn_ipv4_cidr, 1)
  server_ipv6_address = cidrhost(var.vpn_ipv6_cidr, 1)

  client_configs = [
    for idx in range(var.client_count) : {
      ipv4_address = cidrhost(var.vpn_ipv4_cidr, idx + 2)
      ipv6_address = cidrhost(var.vpn_ipv6_cidr, idx + 2)
      private_key  = wireguard_asymmetric_key.clients[idx].private_key
      public_key   = wireguard_asymmetric_key.clients[idx].public_key
    }
  ]

  peer_configs = join("\n", [
    for client in local.client_configs : <<-EOT
    [Peer]
    PublicKey = ${client.public_key}
    AllowedIPs = ${client.ipv4_address}/32,${client.ipv6_address}/128
    EOT
  ])
}

data "template_file" "user_data" {
  template = file("user-data.tpl")

  vars = {
    server_private_key  = wireguard_asymmetric_key.server.private_key
    server_ipv4_address = "${local.server_ipv4_address}/32"
    server_ipv6_address = "${local.server_ipv6_address}/128"
    peer_configs        = local.peer_configs
    interface           = var.interface
  }
}

# Create Instance
resource "aws_lightsail_instance" "vpn" {
  name              = "wireguard-vpn"
  availability_zone = "${var.region}a"
  blueprint_id      = var.instance_blueprint
  bundle_id         = var.instance_bundle
  key_pair_name     = aws_lightsail_key_pair.vpn.name
  ip_address_type   = "dualstack"

  user_data = data.template_file.user_data.rendered

  tags = {
    name = "wireguard-vpn"
  }
}

# Firewall
resource "aws_lightsail_instance_public_ports" "vpn" {
  instance_name = aws_lightsail_instance.vpn.name

  port_info {
    protocol  = "udp"
    from_port = 51820
    to_port   = 51820
  }

  port_info {
    protocol  = "tcp"
    from_port = 22
    to_port   = 22
  }
}

