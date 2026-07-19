variable "application_epg_dn" {
  type        = string
  description = <<-EOT
    Distinguished Name (DN) of the parent Application EPG this uSeg criteria
    (fvCrtrn) is created under (e.g. module.epg.id, DN format
    uni/tn-{name}/ap-{name}/epg-{name}). Wired to the block statement's
    parent_dn. Required — a uSeg block statement cannot exist outside an
    Application EPG, and it is meaningful only on a `useg` (attribute-based)
    EPG.
  EOT

  validation {
    condition     = can(regex("^uni/tn-[^/]+/ap-[^/]+/epg-[^/]+$", var.application_epg_dn))
    error_message = "application_epg_dn must be an Application EPG DN of the form uni/tn-{tenant}/ap-{profile}/epg-{name}."
  }
}

variable "epg_useg_block_statement" {
  description = <<-EOT
    The EPG uSeg block statement to manage (resource
    aci_epg_useg_block_statement, class fvCrtrn, DN
    uni/tn-{name}/ap-{name}/epg-{name}/crtrn).

    A uSeg block statement is the root matching-criteria container of a
    microsegmented (attribute-based) EPG: it holds the top-level match
    operator (all/any) that combines every IP, MAC, DNS, VM, AD-group
    attribute, and nested sub-block statement created underneath it. It is a
    singleton per EPG — APIC computes its DN without a user-supplied name
    segment. The minimal call produces the safe object: `match = "any"` (an
    endpoint matches if it satisfies any one criterion) and `scope =
    "scope-bd"` (matching is confined to the endpoint's own bridge domain).

    object({
      name        = optional(string, null)                     # Optional label; not part of the DN (fvCrtrn is a per-EPG singleton).
      match       = optional(string, "any")                    # all | any. Matching rule combining the child attributes/sub-blocks.
      scope       = optional(string, "scope-bd")                # scope-bd | scope-vrf. Matching scope for the criteria.
      precedence  = optional(string, null)                     # Optional precedence marker (ACI 4.1(1i)+); null leaves the provider default.
      annotation  = optional(string, "orchestrator:terraform") # ACI annotation marker; preserved so Terraform-managed objects are identifiable in APIC.
      name_alias  = optional(string, null)                     # Display alias shown in the APIC GUI.
      description = optional(string, null)                     # Free-form description.
      owner_key   = optional(string, null)                     # Client key for entity correlation.
      owner_tag   = optional(string, null)                     # Client tag (e.g. who/what created the object).
      annotations = optional(map(string), {})                  # ACI tagAnnotation {key,value} pairs, given as a {key = value} map. Empty manages none.
      tags        = optional(map(string), {})                  # ACI tagTag {key,value} pairs, given as a {key = value} map. Empty manages none.
    })
  EOT

  type = object({
    name        = optional(string, null)
    match       = optional(string, "any")
    scope       = optional(string, "scope-bd")
    precedence  = optional(string, null)
    annotation  = optional(string, "orchestrator:terraform")
    name_alias  = optional(string, null)
    description = optional(string, null)
    owner_key   = optional(string, null)
    owner_tag   = optional(string, null)
    annotations = optional(map(string), {})
    tags        = optional(map(string), {})
  })

  default = {}

  validation {
    condition     = var.epg_useg_block_statement.name == null || (length(var.epg_useg_block_statement.name) >= 1 && length(var.epg_useg_block_statement.name) <= 64)
    error_message = "epg_useg_block_statement.name, if set, must be 1-64 characters (the ACI managed-object name limit)."
  }
  validation {
    condition     = var.epg_useg_block_statement.name == null || can(regex("^[a-zA-Z0-9_.:-]+$", var.epg_useg_block_statement.name))
    error_message = "epg_useg_block_statement.name, if set, may contain only letters, digits, and the characters _ . : - (ACI naming rules)."
  }
  validation {
    condition     = contains(["all", "any"], var.epg_useg_block_statement.match)
    error_message = "epg_useg_block_statement.match must be one of: all, any."
  }
  validation {
    condition     = contains(["scope-bd", "scope-vrf"], var.epg_useg_block_statement.scope)
    error_message = "epg_useg_block_statement.scope must be one of: scope-bd, scope-vrf."
  }
}

variable "sub_block_statements" {
  description = <<-EOT
    Nested uSeg sub-block statements under the block statement (resource
    aci_epg_useg_sub_block_statement, class fvSCrtrn, DN
    uni/tn-{name}/ap-{name}/epg-{name}/crtrn/crtrn-{name}), as a map keyed by
    a stable natural key — typically the sub-block name. A sub-block groups
    a subset of attributes under its own match operator, nested inside the
    parent block statement's overall match. Empty (the default) creates none.

    map(object({
      name        = string                                     # REQUIRED. Sub-block name; 1-64 chars.
      match       = optional(string, "any")                    # all | any. Matching rule for attributes nested under this sub-block.
      annotation  = optional(string, "orchestrator:terraform")
      name_alias  = optional(string, null)
      description = optional(string, null)
      owner_key   = optional(string, null)
      owner_tag   = optional(string, null)
      annotations = optional(map(string), {})
      tags        = optional(map(string), {})
    }))
  EOT

  type = map(object({
    name        = string
    match       = optional(string, "any")
    annotation  = optional(string, "orchestrator:terraform")
    name_alias  = optional(string, null)
    description = optional(string, null)
    owner_key   = optional(string, null)
    owner_tag   = optional(string, null)
    annotations = optional(map(string), {})
    tags        = optional(map(string), {})
  }))

  default = {}

  validation {
    condition = alltrue([
      for k, s in var.sub_block_statements : length(s.name) >= 1 && length(s.name) <= 64
    ])
    error_message = "Every sub_block_statements[*].name must be 1-64 characters (the ACI managed-object name limit)."
  }
  validation {
    condition = alltrue([
      for k, s in var.sub_block_statements : can(regex("^[a-zA-Z0-9_.:-]+$", s.name))
    ])
    error_message = "Every sub_block_statements[*].name may contain only letters, digits, and the characters _ . : - (ACI naming rules)."
  }
  validation {
    condition = alltrue([
      for k, s in var.sub_block_statements : contains(["all", "any"], s.match)
    ])
    error_message = "Every sub_block_statements[*].match must be one of: all, any."
  }
}

variable "ip_attributes" {
  description = <<-EOT
    IP attributes under the block statement (resource
    aci_epg_useg_ip_attribute, class fvIpAttr, DN
    uni/tn-{name}/ap-{name}/epg-{name}/crtrn/ipattr-{name}), as a map keyed
    by a stable natural key — typically the attribute name. Each entry
    matches endpoints by a device IP address. Empty (the default) creates
    none.

    map(object({
      name           = string                                     # REQUIRED. Attribute name; 1-64 chars.
      ip             = string                                     # REQUIRED. Device IP address to match (e.g. "10.0.1.10").
      use_epg_subnet = optional(bool, false)                      # Use a previously configured EPG subnet as the IP filter instead of `ip`. Off by default.
      annotation     = optional(string, "orchestrator:terraform")
      name_alias     = optional(string, null)
      description    = optional(string, null)
      owner_key      = optional(string, null)
      owner_tag      = optional(string, null)
      annotations    = optional(map(string), {})
      tags           = optional(map(string), {})
    }))
  EOT

  type = map(object({
    name           = string
    ip             = string
    use_epg_subnet = optional(bool, false)
    annotation     = optional(string, "orchestrator:terraform")
    name_alias     = optional(string, null)
    description    = optional(string, null)
    owner_key      = optional(string, null)
    owner_tag      = optional(string, null)
    annotations    = optional(map(string), {})
    tags           = optional(map(string), {})
  }))

  default = {}

  validation {
    condition = alltrue([
      for k, a in var.ip_attributes : length(a.name) >= 1 && length(a.name) <= 64
    ])
    error_message = "Every ip_attributes[*].name must be 1-64 characters (the ACI managed-object name limit)."
  }
  validation {
    condition = alltrue([
      for k, a in var.ip_attributes : can(regex("^[a-zA-Z0-9_.:-]+$", a.name))
    ])
    error_message = "Every ip_attributes[*].name may contain only letters, digits, and the characters _ . : - (ACI naming rules)."
  }
}

variable "mac_attributes" {
  description = <<-EOT
    MAC attributes under the block statement (resource
    aci_epg_useg_mac_attribute, class fvMacAttr, DN
    uni/tn-{name}/ap-{name}/epg-{name}/crtrn/macattr-{name}), as a map keyed
    by a stable natural key — typically the attribute name. Each entry
    matches endpoints by a MAC address. Empty (the default) creates none.

    map(object({
      name        = string                                     # REQUIRED. Attribute name; 1-64 chars.
      mac         = string                                     # REQUIRED. MAC address to match (e.g. "AA:BB:CC:DD:EE:FF").
      annotation  = optional(string, "orchestrator:terraform")
      name_alias  = optional(string, null)
      description = optional(string, null)
      owner_key   = optional(string, null)
      owner_tag   = optional(string, null)
      annotations = optional(map(string), {})
      tags        = optional(map(string), {})
    }))
  EOT

  type = map(object({
    name        = string
    mac         = string
    annotation  = optional(string, "orchestrator:terraform")
    name_alias  = optional(string, null)
    description = optional(string, null)
    owner_key   = optional(string, null)
    owner_tag   = optional(string, null)
    annotations = optional(map(string), {})
    tags        = optional(map(string), {})
  }))

  default = {}

  validation {
    condition = alltrue([
      for k, a in var.mac_attributes : length(a.name) >= 1 && length(a.name) <= 64
    ])
    error_message = "Every mac_attributes[*].name must be 1-64 characters (the ACI managed-object name limit)."
  }
  validation {
    condition = alltrue([
      for k, a in var.mac_attributes : can(regex("^[a-zA-Z0-9_.:-]+$", a.name))
    ])
    error_message = "Every mac_attributes[*].name may contain only letters, digits, and the characters _ . : - (ACI naming rules)."
  }
}

variable "dns_attributes" {
  description = <<-EOT
    DNS attributes under the block statement (resource
    aci_epg_useg_dns_attribute, class fvDnsAttr, DN
    uni/tn-{name}/ap-{name}/epg-{name}/crtrn/dnsattr-{name}), as a map keyed
    by a stable natural key — typically the attribute name. Each entry
    matches endpoints by a domain-name filter. Empty (the default) creates
    none.

    map(object({
      name        = string                                     # REQUIRED. Attribute name; 1-64 chars.
      filter      = optional(string, null)                     # Domain name filter (e.g. "*.example.com"). null leaves the provider default.
      annotation  = optional(string, "orchestrator:terraform")
      name_alias  = optional(string, null)
      description = optional(string, null)
      owner_key   = optional(string, null)
      owner_tag   = optional(string, null)
      annotations = optional(map(string), {})
      tags        = optional(map(string), {})
    }))
  EOT

  type = map(object({
    name        = string
    filter      = optional(string, null)
    annotation  = optional(string, "orchestrator:terraform")
    name_alias  = optional(string, null)
    description = optional(string, null)
    owner_key   = optional(string, null)
    owner_tag   = optional(string, null)
    annotations = optional(map(string), {})
    tags        = optional(map(string), {})
  }))

  default = {}

  validation {
    condition = alltrue([
      for k, a in var.dns_attributes : length(a.name) >= 1 && length(a.name) <= 64
    ])
    error_message = "Every dns_attributes[*].name must be 1-64 characters (the ACI managed-object name limit)."
  }
  validation {
    condition = alltrue([
      for k, a in var.dns_attributes : can(regex("^[a-zA-Z0-9_.:-]+$", a.name))
    ])
    error_message = "Every dns_attributes[*].name may contain only letters, digits, and the characters _ . : - (ACI naming rules)."
  }
}

variable "vm_attributes" {
  description = <<-EOT
    VM attributes under the block statement (resource
    aci_epg_useg_vm_attribute, class fvVmAttr, DN
    uni/tn-{name}/ap-{name}/epg-{name}/crtrn/vmattr-{name}), as a map keyed
    by a stable natural key — typically the attribute name. Each entry
    matches endpoints by a VMM-derived property (VM name, guest OS, custom
    label, tag, and so on) compared against `value` with `operator`. Empty
    (the default) creates none.

    map(object({
      name        = string                                     # REQUIRED. Attribute name; 1-64 chars.
      value       = string                                     # REQUIRED. Value to match against the selected `type`.
      type        = optional(string, "vm-name")                # custom-label | domain | guest-os | hv | rootContName | tag | vm | vm-folder | vm-name | vmfolder-path | vnic.
      operator    = optional(string, "equals")                  # contains | endsWith | equals | notEquals | startsWith.
      category    = optional(string, null)                     # Required companion value when type = custom-label or tag (the label/tag category). null otherwise.
      label_name  = optional(string, null)                     # Required companion value when type = custom-label (the label name). null otherwise.
      annotation  = optional(string, "orchestrator:terraform")
      name_alias  = optional(string, null)
      description = optional(string, null)
      owner_key   = optional(string, null)
      owner_tag   = optional(string, null)
      annotations = optional(map(string), {})
      tags        = optional(map(string), {})
    }))
  EOT

  type = map(object({
    name        = string
    value       = string
    type        = optional(string, "vm-name")
    operator    = optional(string, "equals")
    category    = optional(string, null)
    label_name  = optional(string, null)
    annotation  = optional(string, "orchestrator:terraform")
    name_alias  = optional(string, null)
    description = optional(string, null)
    owner_key   = optional(string, null)
    owner_tag   = optional(string, null)
    annotations = optional(map(string), {})
    tags        = optional(map(string), {})
  }))

  default = {}

  validation {
    condition = alltrue([
      for k, a in var.vm_attributes : length(a.name) >= 1 && length(a.name) <= 64
    ])
    error_message = "Every vm_attributes[*].name must be 1-64 characters (the ACI managed-object name limit)."
  }
  validation {
    condition = alltrue([
      for k, a in var.vm_attributes : can(regex("^[a-zA-Z0-9_.:-]+$", a.name))
    ])
    error_message = "Every vm_attributes[*].name may contain only letters, digits, and the characters _ . : - (ACI naming rules)."
  }
  validation {
    condition = alltrue([
      for k, a in var.vm_attributes : contains([
        "custom-label", "domain", "guest-os", "hv", "rootContName", "tag", "vm", "vm-folder", "vm-name", "vmfolder-path", "vnic"
      ], a.type)
    ])
    error_message = "Every vm_attributes[*].type must be one of: custom-label, domain, guest-os, hv, rootContName, tag, vm, vm-folder, vm-name, vmfolder-path, vnic."
  }
  validation {
    condition = alltrue([
      for k, a in var.vm_attributes : contains(["contains", "endsWith", "equals", "notEquals", "startsWith"], a.operator)
    ])
    error_message = "Every vm_attributes[*].operator must be one of: contains, endsWith, equals, notEquals, startsWith."
  }
}

variable "ad_group_attributes" {
  description = <<-EOT
    AD group attributes under the block statement (resource
    aci_epg_useg_ad_group_attribute, class fvIdGroupAttr, DN
    uni/tn-{name}/ap-{name}/epg-{name}/crtrn/idgattr-[{selector}]), as a map
    keyed by a stable natural key — typically the attribute name. Each entry
    matches endpoints by Active Directory group membership, identified by
    `selector` (a DN or expression that selects an identity group). Empty
    (the default) creates none.

    map(object({
      name        = optional(string, null)                     # Optional label; not part of the DN (the DN embeds `selector`).
      selector    = string                                     # REQUIRED. DN or expression selecting an identity group, e.g. "adepg/authsvr-{name}/grpcont/dom-{domain}/grp-{group}".
      annotation  = optional(string, "orchestrator:terraform")
      name_alias  = optional(string, null)
      description = optional(string, null)
      owner_key   = optional(string, null)
      owner_tag   = optional(string, null)
      annotations = optional(map(string), {})
      tags        = optional(map(string), {})
    }))
  EOT

  type = map(object({
    name        = optional(string, null)
    selector    = string
    annotation  = optional(string, "orchestrator:terraform")
    name_alias  = optional(string, null)
    description = optional(string, null)
    owner_key   = optional(string, null)
    owner_tag   = optional(string, null)
    annotations = optional(map(string), {})
    tags        = optional(map(string), {})
  }))

  default = {}

  validation {
    condition = alltrue([
      for k, a in var.ad_group_attributes : length(a.selector) >= 1
    ])
    error_message = "Every ad_group_attributes[*].selector must be a non-empty DN or expression identifying an AD identity group."
  }
  validation {
    condition = alltrue([
      for k, a in var.ad_group_attributes : a.name == null || (length(a.name) >= 1 && length(a.name) <= 64 && can(regex("^[a-zA-Z0-9_.:-]+$", a.name)))
    ])
    error_message = "Every ad_group_attributes[*].name, if set, must be 1-64 characters using only letters, digits, and _ . : - (ACI naming rules)."
  }
}
