locals {
  cloudflare_ipv4_cidrs = [
    "173.245.48.0/20",
    "103.21.244.0/22",
    "103.22.200.0/22",
    "103.31.4.0/22",
    "141.101.64.0/18",
    "108.162.192.0/18",
    "190.93.240.0/20",
    "188.114.96.0/20",
    "197.234.240.0/22",
    "198.41.128.0/17",
    "162.158.0.0/15",
    "104.16.0.0/13",
    "104.24.0.0/14",
    "172.64.0.0/13",
    "131.0.72.0/22"
  ]

  stack_config_raw = try(yamldecode(file(var.stack_config_path)), {})

  network = merge(
    {
      vcn_cidr                   = "10.0.0.0/16"
      subnet_cidr                = "10.0.1.0/24"
      ssh_allowed_cidrs          = []
      enable_icmp                = false
      lock_origin_to_cloudflare  = true
      origin_tcp_ports           = [80, 443]
      origin_allowed_cidrs       = ["0.0.0.0/0"]
    },
    try(local.stack_config_raw.network, {})
  )

  instance_defaults = {
    shape            = "VM.Standard.A1.Flex"
    ocpus            = 2
    memory_gbs       = 12
    assign_public_ip = true
  }

  instances = length(try(local.stack_config_raw.instances, {})) > 0 ? try(local.stack_config_raw.instances, {}) : {
    "${var.instance_name_prefix}-1" = {
      hostname_label = "${var.instance_name_prefix}1"
    }
    "${var.instance_name_prefix}-2" = {
      hostname_label = "${var.instance_name_prefix}2"
    }
  }

  instance_keys = sort(keys(local.instances))

  dns = merge(
    {
      enabled = true
      records = []
    },
    try(local.stack_config_raw.dns, {})
  )

  dns_records = local.dns.enabled ? {
    for record in try(local.dns.records, []) :
    "${upper(try(record.type, "A"))}-${record.name}" => record
  } : {}

  origin_allowed_sources = local.network.lock_origin_to_cloudflare ? local.cloudflare_ipv4_cidrs : local.network.origin_allowed_cidrs

  origin_ingress_rules = flatten([
    for source in local.origin_allowed_sources : [
      for port in local.network.origin_tcp_ports : {
        source = source
        port   = port
      }
    ]
  ])
}
