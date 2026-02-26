provider "oci" {
  tenancy_ocid     = var.oci_tenancy_ocid
  user_ocid        = var.oci_user_ocid
  fingerprint      = var.oci_fingerprint
  private_key      = var.oci_private_key
  region           = var.oci_region
}

data "oci_identity_availability_domains" "ads" {
  compartment_id = var.oci_compartment_ocid
}

data "oci_core_images" "oracle_linux" {
  compartment_id           = var.oci_compartment_ocid
  operating_system         = "Oracle Linux"
  operating_system_version = "9"
  shape                    = "VM.Standard.A1.Flex"
  sort_by                  = "TIMECREATED"
  sort_order               = "DESC"
}

resource "oci_core_vcn" "main" {
  compartment_id = var.oci_compartment_ocid
  cidr_blocks    = [local.network.vcn_cidr]
  display_name   = "main-vcn"
}

resource "oci_core_internet_gateway" "igw" {
  compartment_id = var.oci_compartment_ocid
  vcn_id         = oci_core_vcn.main.id
  display_name   = "main-igw"
}

resource "oci_core_route_table" "default" {
  compartment_id = var.oci_compartment_ocid
  vcn_id         = oci_core_vcn.main.id
  display_name   = "default-route"
  route_rules {
    destination       = "0.0.0.0/0"
    destination_type  = "CIDR_BLOCK"
    network_entity_id = oci_core_internet_gateway.igw.id
  }
}

resource "oci_core_subnet" "public" {
  compartment_id             = var.oci_compartment_ocid
  vcn_id                     = oci_core_vcn.main.id
  cidr_block                 = local.network.subnet_cidr
  display_name               = "public"
  prohibit_public_ip_on_vnic = false
  route_table_id             = oci_core_route_table.default.id
}

resource "oci_core_security_list" "public" {
  compartment_id = var.oci_compartment_ocid
  vcn_id         = oci_core_vcn.main.id
  display_name   = "public-sl"

  egress_security_rules {
    destination = "0.0.0.0/0"
    protocol    = "all"
  }

  dynamic "ingress_security_rules" {
    for_each = {
      for rule in local.origin_ingress_rules :
      "${rule.source}-${rule.port}" => rule
    }
    content {
      protocol = "6"
      source   = ingress_security_rules.value.source
      tcp_options {
        min = ingress_security_rules.value.port
        max = ingress_security_rules.value.port
      }
    }
  }

  dynamic "ingress_security_rules" {
    for_each = toset(local.network.ssh_allowed_cidrs)
    content {
      protocol = "6"
      source   = ingress_security_rules.value
      tcp_options {
        min = 22
        max = 22
      }
    }
  }

  dynamic "ingress_security_rules" {
    for_each = local.network.enable_icmp ? [1] : []
    content {
      protocol = "1"
      source   = "0.0.0.0/0"
    }
  }
}

resource "oci_core_instance" "vm" {
  for_each       = local.instances
  compartment_id = var.oci_compartment_ocid
  display_name   = each.key
  availability_domain = data.oci_identity_availability_domains.ads.availability_domains[
    index(local.instance_keys, each.key) % length(data.oci_identity_availability_domains.ads.availability_domains)
  ].name
  shape = try(each.value.shape, local.instance_defaults.shape)

  shape_config {
    ocpus         = try(each.value.ocpus, local.instance_defaults.ocpus)
    memory_in_gbs = try(each.value.memory_gbs, local.instance_defaults.memory_gbs)
  }

  source_details {
    source_id   = data.oci_core_images.oracle_linux.images[0].id
    source_type = "image"
  }

  create_vnic_details {
    subnet_id              = oci_core_subnet.public.id
    assign_public_ip       = try(each.value.assign_public_ip, local.instance_defaults.assign_public_ip)
    hostname_label         = try(each.value.hostname_label, replace(each.key, "_", "-"))
    skip_source_dest_check = false
    nsg_ids                = []
    security_list_ids      = [oci_core_security_list.public.id]
  }

  metadata = var.ssh_public_key != "" ? {
    ssh_authorized_keys = var.ssh_public_key
  } : {}

  preserve_boot_volume = false
}
