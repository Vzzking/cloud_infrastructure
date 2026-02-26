# OCI
variable "oci_tenancy_ocid" {
  type      = string
  sensitive = true
}

variable "oci_user_ocid" {
  type      = string
  sensitive = true
}

variable "oci_fingerprint" {
  type      = string
  sensitive = true
}

variable "oci_private_key" {
  type      = string
  sensitive = true
}

variable "oci_region" {
  type = string
}

variable "oci_compartment_ocid" {
  type      = string
  sensitive = true
}

# Cloudflare
variable "cloudflare_api_token" {
  type      = string
  sensitive = true
}

variable "cloudflare_zone_id" {
  type      = string
  sensitive = true
}

# YAML stack config path (instances, networking, DNS records)
variable "stack_config_path" {
  type        = string
  default     = "stack.yaml"
  description = "Path to YAML stack config file."
}

# Optional
variable "instance_name_prefix" {
  type    = string
  default = "test-vm"
}

variable "ssh_public_key" {
  type      = string
  sensitive = true
  default   = ""
}
