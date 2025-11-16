# variables.tf
variable "region" {
  description = "AWS region"
  type        = string
  default     = "eu-central-1"
}

variable "instance_blueprint" {
  description = "Lightsail instance blueprint"
  type        = string
  default     = "ubuntu_24_04"
}

variable "instance_bundle" {
  description = "Lightsail instance bundle"
  type        = string
  default     = "nano_3_0"
}

variable "client_count" {
  description = "Number of WireGuard clients to create"
  type        = number
  default     = 10
}

variable "vpn_ipv4_cidr" {
  description = "IPv4 CIDR for WireGuard VPN"
  type        = string
  default     = "10.35.0.0/24"
}

variable "vpn_ipv6_cidr" {
  description = "IPv6 CIDR for WireGuard VPN"
  type        = string
  default     = "fd00:10:35::/64"
}

variable "use_ipv6_endpoint" {
  description = "Use IPv6 endpoint in client config, otherwise use IPv4"
  default     = false
}

variable "interface" {
  description = "Default network interface on the instance"
  default     = "ens5"
}

