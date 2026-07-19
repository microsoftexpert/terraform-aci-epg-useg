# ── Keystone: the uSeg block statement ──────────────────────────────────────────
# The block statement (fvCrtrn) is the root matching-criteria container of a
# microsegmented (attribute-based) EPG; its id is the Distinguished Name
# uni/tn-{tenant}/ap-{profile}/epg-{name}/crtrn. It is a per-EPG singleton — APIC
# computes the DN without a user-supplied name segment. The parent Application EPG
# is referenced through parent_dn (the current attribute; there is no legacy
# tenant_dn attribute on this resource).
resource "aci_epg_useg_block_statement" "this" {
  parent_dn  = var.application_epg_dn
  name       = var.epg_useg_block_statement.name
  match      = var.epg_useg_block_statement.match
  scope      = var.epg_useg_block_statement.scope
  precedence = var.epg_useg_block_statement.precedence

  # Metadata tail.
  annotation  = var.epg_useg_block_statement.annotation
  name_alias  = var.epg_useg_block_statement.name_alias
  description = var.epg_useg_block_statement.description
  owner_key   = var.epg_useg_block_statement.owner_key
  owner_tag   = var.epg_useg_block_statement.owner_tag

  # ACI metadata lists (tagAnnotation / tagTag). Accepted as {key = value} maps for
  # ergonomics and converted to the provider's {key, value} object shape. Left null
  # when empty so the module never fights provider-computed state.
  annotations = length(var.epg_useg_block_statement.annotations) > 0 ? [
    for k, v in var.epg_useg_block_statement.annotations : { key = k, value = v }
  ] : null
  tags = length(var.epg_useg_block_statement.tags) > 0 ? [
    for k, v in var.epg_useg_block_statement.tags : { key = k, value = v }
  ] : null
}

# ── Children: sub-block statements ───────────────────────────────────────────────
# Nested criteria groups (fvSCrtrn), each with its own match operator, created
# under the block statement's DN via parent_dn. Keyed by a stable natural key so
# inserts/removals never churn the whole set.
resource "aci_epg_useg_sub_block_statement" "this" {
  for_each = var.sub_block_statements

  parent_dn = aci_epg_useg_block_statement.this.id
  name      = each.value.name
  match     = each.value.match

  annotation  = each.value.annotation
  name_alias  = each.value.name_alias
  description = each.value.description
  owner_key   = each.value.owner_key
  owner_tag   = each.value.owner_tag

  annotations = length(each.value.annotations) > 0 ? [
    for k, v in each.value.annotations : { key = k, value = v }
  ] : null
  tags = length(each.value.tags) > 0 ? [
    for k, v in each.value.tags : { key = k, value = v }
  ] : null
}

# ── Children: IP attributes ──────────────────────────────────────────────────────
# Endpoint-matching criteria by IP address (fvIpAttr), under the block statement.
resource "aci_epg_useg_ip_attribute" "this" {
  for_each = var.ip_attributes

  parent_dn      = aci_epg_useg_block_statement.this.id
  name           = each.value.name
  ip             = each.value.ip
  use_epg_subnet = each.value.use_epg_subnet ? "yes" : "no"

  annotation  = each.value.annotation
  name_alias  = each.value.name_alias
  description = each.value.description
  owner_key   = each.value.owner_key
  owner_tag   = each.value.owner_tag

  annotations = length(each.value.annotations) > 0 ? [
    for k, v in each.value.annotations : { key = k, value = v }
  ] : null
  tags = length(each.value.tags) > 0 ? [
    for k, v in each.value.tags : { key = k, value = v }
  ] : null
}

# ── Children: MAC attributes ─────────────────────────────────────────────────────
# Endpoint-matching criteria by MAC address (fvMacAttr), under the block statement.
resource "aci_epg_useg_mac_attribute" "this" {
  for_each = var.mac_attributes

  parent_dn = aci_epg_useg_block_statement.this.id
  name      = each.value.name
  mac       = each.value.mac

  annotation  = each.value.annotation
  name_alias  = each.value.name_alias
  description = each.value.description
  owner_key   = each.value.owner_key
  owner_tag   = each.value.owner_tag

  annotations = length(each.value.annotations) > 0 ? [
    for k, v in each.value.annotations : { key = k, value = v }
  ] : null
  tags = length(each.value.tags) > 0 ? [
    for k, v in each.value.tags : { key = k, value = v }
  ] : null
}

# ── Children: DNS attributes ──────────────────────────────────────────────────────
# Endpoint-matching criteria by domain-name filter (fvDnsAttr), under the block
# statement.
resource "aci_epg_useg_dns_attribute" "this" {
  for_each = var.dns_attributes

  parent_dn = aci_epg_useg_block_statement.this.id
  name      = each.value.name
  filter    = each.value.filter

  annotation  = each.value.annotation
  name_alias  = each.value.name_alias
  description = each.value.description
  owner_key   = each.value.owner_key
  owner_tag   = each.value.owner_tag

  annotations = length(each.value.annotations) > 0 ? [
    for k, v in each.value.annotations : { key = k, value = v }
  ] : null
  tags = length(each.value.tags) > 0 ? [
    for k, v in each.value.tags : { key = k, value = v }
  ] : null
}

# ── Children: VM attributes ──────────────────────────────────────────────────────
# Endpoint-matching criteria by a VMM-derived property (fvVmAttr), under the block
# statement.
resource "aci_epg_useg_vm_attribute" "this" {
  for_each = var.vm_attributes

  parent_dn  = aci_epg_useg_block_statement.this.id
  name       = each.value.name
  value      = each.value.value
  type       = each.value.type
  operator   = each.value.operator
  category   = each.value.category
  label_name = each.value.label_name

  annotation  = each.value.annotation
  name_alias  = each.value.name_alias
  description = each.value.description
  owner_key   = each.value.owner_key
  owner_tag   = each.value.owner_tag

  annotations = length(each.value.annotations) > 0 ? [
    for k, v in each.value.annotations : { key = k, value = v }
  ] : null
  tags = length(each.value.tags) > 0 ? [
    for k, v in each.value.tags : { key = k, value = v }
  ] : null
}

# ── Children: AD group attributes ────────────────────────────────────────────────
# Endpoint-matching criteria by Active Directory identity-group membership
# (fvIdGroupAttr), under the block statement.
resource "aci_epg_useg_ad_group_attribute" "this" {
  for_each = var.ad_group_attributes

  parent_dn = aci_epg_useg_block_statement.this.id
  name      = each.value.name
  selector  = each.value.selector

  annotation  = each.value.annotation
  name_alias  = each.value.name_alias
  description = each.value.description
  owner_key   = each.value.owner_key
  owner_tag   = each.value.owner_tag

  annotations = length(each.value.annotations) > 0 ? [
    for k, v in each.value.annotations : { key = k, value = v }
  ] : null
  tags = length(each.value.tags) > 0 ? [
    for k, v in each.value.tags : { key = k, value = v }
  ] : null
}
