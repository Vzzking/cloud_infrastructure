provider "cloudflare" {
  api_token = var.cloudflare_api_token
}

resource "cloudflare_record" "records" {
  for_each = local.dns_records
  zone_id  = var.cloudflare_zone_id
  name     = each.value.name
  content = (
    try(each.value.instance, null) != null
    ? oci_core_instance.vm[each.value.instance].public_ip
    : (
      startswith(tostring(try(each.value.content, "")), "$")
      ? oci_core_instance.vm[trimprefix(each.value.content, "$")].public_ip
      : each.value.content
    )
  )
  type     = upper(try(each.value.type, "A"))
  proxied  = try(each.value.proxied, true)
  ttl      = try(each.value.ttl, 1)

  lifecycle {
    precondition {
      condition     = try(each.value.instance, null) != null || try(each.value.content, null) != null
      error_message = "DNS record must define either instance or content."
    }

    precondition {
      condition = (
        try(each.value.instance, null) == null
        || contains(keys(local.instances), each.value.instance)
      )
      error_message = "DNS record instance must reference a declared instance in stack.yaml."
    }

    precondition {
      condition = (
        !startswith(tostring(try(each.value.content, "")), "$")
        || contains(keys(local.instances), trimprefix(each.value.content, "$"))
      )
      error_message = "When content starts with $, it must reference an existing instance name."
    }

    precondition {
      condition     = try(each.value.proxied, true) == true
      error_message = "All DNS records must be proxied=true to avoid exposing origin."
    }
  }
}
