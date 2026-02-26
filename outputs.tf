output "instance_public_ips" {
  description = "Public IPs of test instances"
  value       = { for name, vm in oci_core_instance.vm : name => vm.public_ip }
  sensitive   = true
}

output "instance_ids" {
  description = "OCIDs of test instances"
  value       = { for name, vm in oci_core_instance.vm : name => vm.id }
  sensitive   = true
}

output "instance_names" {
  description = "Display names of test instances"
  value       = keys(oci_core_instance.vm)
  sensitive   = true
}

output "cloudflare_record_names" {
  description = "DNS record names (subdomains) in Cloudflare"
  value       = [for record in cloudflare_record.records : record.name]
  sensitive   = true
}
