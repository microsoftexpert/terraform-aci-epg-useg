output "id" {
  description = <<-EOT
    Distinguished Name (DN) of the uSeg block statement —
    uni/tn-{tenant}/ap-{profile}/epg-{name}/crtrn. This is the primary
    cross-module reference: it doubles as the parent_dn for every child
    attribute/sub-block resource this module manages, and can be read by
    callers for audit.
  EOT
  value       = aci_epg_useg_block_statement.this.id
}

output "match" {
  description = "The block statement's matching rule (fvCrtrn.match): all | any."
  value       = aci_epg_useg_block_statement.this.match
}

output "sub_block_statement_dns" {
  description = "Map of sub_block_statements key => sub-block statement DN (fvSCrtrn) for every managed sub-block."
  value       = { for k, r in aci_epg_useg_sub_block_statement.this : k => r.id }
}

output "ip_attribute_dns" {
  description = "Map of ip_attributes key => IP attribute DN (fvIpAttr) for every managed attribute."
  value       = { for k, r in aci_epg_useg_ip_attribute.this : k => r.id }
}

output "mac_attribute_dns" {
  description = "Map of mac_attributes key => MAC attribute DN (fvMacAttr) for every managed attribute."
  value       = { for k, r in aci_epg_useg_mac_attribute.this : k => r.id }
}

output "dns_attribute_dns" {
  description = "Map of dns_attributes key => DNS attribute DN (fvDnsAttr) for every managed attribute."
  value       = { for k, r in aci_epg_useg_dns_attribute.this : k => r.id }
}

output "vm_attribute_dns" {
  description = "Map of vm_attributes key => VM attribute DN (fvVmAttr) for every managed attribute."
  value       = { for k, r in aci_epg_useg_vm_attribute.this : k => r.id }
}

output "ad_group_attribute_dns" {
  description = "Map of ad_group_attributes key => AD group attribute DN (fvIdGroupAttr) for every managed attribute."
  value       = { for k, r in aci_epg_useg_ad_group_attribute.this : k => r.id }
}
