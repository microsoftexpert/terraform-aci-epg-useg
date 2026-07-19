# SCOPE.md — terraform-aci-epg-useg

## Design intent

Manage a Cisco ACI **EPG uSeg block statement** together with the full family of matching-criteria
children that are meaningless on their own — sub-block statements, IP/MAC/DNS/VM attributes, and AD group
attributes — as one coherent unit. The block statement (`aci_epg_useg_block_statement`, class `fvCrtrn`,
DN `uni/tn-{name}/ap-{name}/epg-{name}/crtrn`) is the keystone: it is the single per-EPG root of a
microsegmented (attribute-based) EPG's matching criteria, and every attribute or nested sub-block that
composes those criteria belongs here rather than in a separate module. The parent Application EPG is owned
by its own module and consumed by reference.

## In scope

- `aci_epg_useg_block_statement.this` — the block statement (single keystone), including its `match` /
  `scope` / `precedence` fields, the metadata tail, and the `annotations` / `tags` key-value lists.
- `aci_epg_useg_sub_block_statement.this` — nested sub-block statements, `for_each` over a typed
  `sub_block_statements` map keyed by a stable natural key (the sub-block name).
- `aci_epg_useg_ip_attribute.this` — IP-address matching criteria, `for_each` over `ip_attributes`.
- `aci_epg_useg_mac_attribute.this` — MAC-address matching criteria, `for_each` over `mac_attributes`.
- `aci_epg_useg_dns_attribute.this` — domain-name matching criteria, `for_each` over `dns_attributes`.
- `aci_epg_useg_vm_attribute.this` — VMM-property matching criteria, `for_each` over `vm_attributes`.
- `aci_epg_useg_ad_group_attribute.this` — AD identity-group matching criteria, `for_each` over
  `ad_group_attributes`.

All six child resources are wired with `parent_dn = aci_epg_useg_block_statement.this.id` — every attribute
and sub-block is created directly under the block statement, not nested under a sub-block statement. Nesting
an attribute under a specific sub-block statement (rather than the top-level block statement) is a rarer,
more advanced pattern and is left to direct resource use outside this module; see Provider gotchas.

## Out of scope / consumed by DN

- The parent Application EPG (`application_epg_dn`) — owned by `terraform-aci-application-epg`, consumed as
  this module's `application_epg_dn` (wired to the block statement's `parent_dn`). The EPG must itself be
  configured for microsegmentation (`aci_application_epg` field `is_attr_based_e_pg` / equivalent) for a
  uSeg block statement to be meaningful — that field is owned by the EPG module.
- Any VMM domain implied by `vm_attributes` — owned by `terraform-aci-vmm-domain` and referenced only
  indirectly (the attribute matches by VM property value, not by domain DN).
- Any AD/identity-management server implied by `ad_group_attributes[*].selector` — external to this
  library; the selector is a free-form DN/expression string.

## Consumes

| Input | Type | Source module |
|---|---|---|
| `application_epg_dn` | string (DN) | terraform-aci-application-epg |
| `epg_useg_block_statement` | object({...}) | caller (match/scope/precedence + metadata tail) |
| `sub_block_statements` | map(object({...})) | caller |
| `ip_attributes` | map(object({...})) | caller |
| `mac_attributes` | map(object({...})) | caller |
| `dns_attributes` | map(object({...})) | caller |
| `vm_attributes` | map(object({...})) | caller |
| `ad_group_attributes` | map(object({...})) | caller |

## 🔑 Required APIC Roles & Privileges

- Role `tenant-admin` (or a custom role with **tenant-epg** write privilege) scoped to the tenant's security
  domain, to create/modify the block statement and every attribute/sub-block beneath it.
- **Read** on the parent Application EPG referenced by `application_epg_dn`.
- **Read** on any VMM domain associated with the EPG when using `vm_attributes` (APIC resolves VM-property
  matches against the VMM inventory it already has visibility into via the EPG's domain association).

## Cisco ACI Prerequisites

- A reachable APIC (`ACI_URL`) whose version is compatible with the `~> 2.20` provider, configured and
  authenticated by the caller (never in this module); in production, `insecure = false` with proper CA
  trust.
- The parent Application EPG (`application_epg_dn`) already exists and is configured as an attribute-based
  (microsegmented) EPG — a uSeg block statement on a non-attribute-based EPG has no forwarding effect.
- For `vm_attributes` to match real endpoints, the EPG must be associated with a VMM domain whose inventory
  exposes the selected `type` (VM name, guest OS, tag, custom label, and so on).
- For `ad_group_attributes` to resolve, the referenced identity-provider/AD-group integration must already
  be configured in the fabric.

## Emits

| Output | Description | Consumed by |
|---|---|---|
| `id` | Block statement DN (`uni/tn-{name}/ap-{name}/epg-{name}/crtrn`) | audits; doubles as this module's own child `parent_dn` |
| `match` | The block statement's top-level matching rule | composition / audit |
| `sub_block_statement_dns` | Map of sub-block key → sub-block DN | audits / downstream reference |
| `ip_attribute_dns` | Map of IP-attribute key → attribute DN | audits / downstream reference |
| `mac_attribute_dns` | Map of MAC-attribute key → attribute DN | audits / downstream reference |
| `dns_attribute_dns` | Map of DNS-attribute key → attribute DN | audits / downstream reference |
| `vm_attribute_dns` | Map of VM-attribute key → attribute DN | audits / downstream reference |
| `ad_group_attribute_dns` | Map of AD-group-attribute key → attribute DN | audits / downstream reference |

## Provider gotchas

- The block statement (`fvCrtrn`) is a **per-EPG singleton** — its DN carries no user-supplied name segment
  (`uni/.../epg-{name}/crtrn`, not `crtrn-{name}`). The optional `name` field is a label only; it does not
  distinguish multiple block statements, because an EPG has at most one.
- The parent is wired through `parent_dn` on every resource in this module; none of the six `aci_epg_useg_*`
  resources exposes a legacy `tenant_dn` attribute — `parent_dn` is the only (and current) parent reference.
- `aci_epg_useg_vm_attribute` and `aci_epg_useg_sub_block_statement` can, per the live provider schema, also
  be created directly under a sub-block statement (nested criteria groups). This module wires every child
  under the top-level block statement DN for a single, coherent parent-addressing model; nest an attribute
  under a specific sub-block by creating it with the provider directly against that sub-block's DN if that
  advanced pattern is required.
- `use_epg_subnet` (`aci_epg_useg_ip_attribute`) is a `yes`/`no` string in the provider; this module
  surfaces it as `bool` and renders the string form.
- `vm_attributes[*].type` values `custom-label` and `tag` expect a companion `category` (and, for
  `custom-label`, a `label_name`) to be meaningful — the provider itself does not enforce this pairing at
  plan time, so a mismatched combination only surfaces at apply.
- `validate_relation_dn` (provider default `true`) does not apply here — none of these resources carries a
  `relation_to_*` attribute; the only DN dependency is the required `parent_dn` chain, which fails at apply
  if the parent EPG (or, for children, the block statement) does not exist.

## Design decisions

- Per this module suite's composite convention, the keystone is `aci_epg_useg_block_statement.this` and
  every attribute/sub-block type is a `for_each` map keyed by a stable natural key (never `count`), so
  inserting or removing one criterion never disturbs another's address in state.
- Per this suite's secure-by-default convention, the minimal call yields `match = "any"` (broadest
  combination logic, but with zero criteria configured the block statement matches nothing) and
  `scope = "scope-bd"` (matching confined to the endpoint's own bridge domain, the narrower of the two
  options) — nothing is created or widened until the caller populates the attribute maps.
- Per this suite's type-is-the-contract convention, every closed enum (`match`, `scope`,
  `vm_attributes[*].type`, `vm_attributes[*].operator`) is validated at plan time against values confirmed
  live against the provider schema, and `annotations` / `tags` are accepted as `{key = value}` maps and
  converted to the provider's list shape.
- Per this suite's identity convention, the block statement `id` (its DN) is emitted first, followed by a
  match summary and a map of child DNs per attribute/sub-block type, for downstream wiring and audit.
