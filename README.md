# 💙 Cisco ACI **EPG uSeg Block Statement** Terraform Module

> Manage a Cisco ACI **EPG uSeg block statement** and its matching-criteria children — the microsegmented (attribute-based) EPG's classification root (class `fvCrtrn`, DN `uni/tn-{name}/ap-{name}/epg-{name}/crtrn`) plus its sub-blocks and IP/MAC/DNS/VM/AD-group attributes — as a typed, secure-by-default building block targeting `CiscoDevNet/aci ~> 2.20`.

![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.3.0-7B42BC?logo=terraform&logoColor=white)
![Provider](https://img.shields.io/badge/CiscoDevNet%2Faci-~%3E%202.20-00BCEB?logo=cisco&logoColor=white)
![Module Version](https://img.shields.io/badge/module-v1.0.0-1F6FEB)
![Type](https://img.shields.io/badge/type-composite-8957E5)
![Resources](https://img.shields.io/badge/resources-7-2E7D32)

## 🧩 Overview

This module manages an ACI EPG uSeg block statement together with its full family of matching-criteria
children as one coherent, secure-by-default unit:

- 🧮 **The block statement** (`aci_epg_useg_block_statement.this`) — the per-EPG singleton root of a
  microsegmented EPG's classification logic, addressed by the Distinguished Name
  `uni/tn-{tenant}/ap-{profile}/epg-{name}/crtrn`.
- 🧩 **Sub-block statements** (`aci_epg_useg_sub_block_statement.this`, `for_each`) — nested criteria groups,
  each with its own `all`/`any` matching rule.
- 🌐 **IP attributes** (`aci_epg_useg_ip_attribute.this`, `for_each`) — endpoint matching by device IP
  address, or by a previously configured EPG subnet.
- 🔗 **MAC attributes** (`aci_epg_useg_mac_attribute.this`, `for_each`) — endpoint matching by MAC address.
- 🌍 **DNS attributes** (`aci_epg_useg_dns_attribute.this`, `for_each`) — endpoint matching by domain-name
  filter.
- 💻 **VM attributes** (`aci_epg_useg_vm_attribute.this`, `for_each`) — endpoint matching by a VMM-derived
  property (VM name, guest OS, tag, custom label, and more), compared with a configurable operator.
- 🪪 **AD group attributes** (`aci_epg_useg_ad_group_attribute.this`, `for_each`) — endpoint matching by
  Active Directory identity-group membership.
- 🏷️ **The ACI metadata tail** on every resource — `annotation` (preserved as `orchestrator:terraform`),
  `name_alias`, and `description`, plus `owner_key` / `owner_tag` and the `annotations` / `tags` key-value
  lists.
- 🔑 **Scope, not credentials** — the block statement takes its parent Application EPG DN
  (`application_epg_dn`) as a required input; authentication and the APIC URL are the caller's provider
  concern and are never module variables.

> 💡 **Why it matters:** a microsegmented EPG's forwarding and contract enforcement are driven entirely by
> this criteria tree — without a block statement (and at least one attribute beneath it), an attribute-based
> EPG classifies nothing. Keeping the block statement and every attribute/sub-block that composes its logic
> in one module means a microsegmentation policy is authored, reviewed, and applied atomically.

## ❤️ Support this project

If these Terraform modules have been helpful to you or your organization, I'd appreciate your support
in any of the following ways:

- ⭐ **Star this repository** to help others discover this Terraform module.
- 🤝 **Connect with me on LinkedIn:** [linkedin.com/in/microsoftexpert](https://www.linkedin.com/in/microsoftexpert)
- ☕ **Buy me a coffee:** [buymeacoffee.com/microsoftexpert](https://buymeacoffee.com/microsoftexpert)

Whether it's a star, a professional connection, or a coffee, every gesture helps keep these modules
actively maintained and continually improving. Thank you for being part of the community!

## 🗺️ Where this fits in the family

```mermaid
graph LR
  epg["terraform-aci-application-epg"]:::sib
  useg["terraform-aci-epg-useg (this module)"]:::this
  crtrn["aci_epg_useg_block_statement - class fvCrtrn - DN uni/tn-{t}/ap-{p}/epg-{e}/crtrn"]:::keystone
  scrtrn["aci_epg_useg_sub_block_statement - class fvSCrtrn (for_each)"]:::keystone
  ipattr["aci_epg_useg_ip_attribute - class fvIpAttr (for_each)"]:::keystone
  macattr["aci_epg_useg_mac_attribute - class fvMacAttr (for_each)"]:::keystone
  dnsattr["aci_epg_useg_dns_attribute - class fvDnsAttr (for_each)"]:::keystone
  vmattr["aci_epg_useg_vm_attribute - class fvVmAttr (for_each)"]:::keystone
  adattr["aci_epg_useg_ad_group_attribute - class fvIdGroupAttr (for_each)"]:::keystone
  vmm["terraform-aci-vmm-domain"]:::sib

  epg -->|"application_epg_dn"| useg
  useg -->|"manages"| crtrn
  useg -->|"for_each sub_block_statements"| scrtrn
  useg -->|"for_each ip_attributes"| ipattr
  useg -->|"for_each mac_attributes"| macattr
  useg -->|"for_each dns_attributes"| dnsattr
  useg -->|"for_each vm_attributes"| vmattr
  useg -->|"for_each ad_group_attributes"| adattr
  vmm -->|"domain association (via EPG)"| vmattr

  classDef this fill:#00BCEB,color:#fff,stroke:#00BCEB;
  classDef keystone fill:#0D274D,color:#fff,stroke:#0D274D;
  classDef sib fill:#f5f5f5,color:#333,stroke:#cccccc;
```

The block statement sits under the Application EPG (its parent, via `application_epg_dn`) as the
classification root that determines how the EPG matches endpoints for microsegmentation. VM attributes
resolve their matched properties against the VMM domain the EPG is already associated with; every other
attribute type is self-contained (IP, MAC, DNS filter, or AD-group selector).

## 🧬 What this module builds

```mermaid
graph TD
  epgdn["application_epg_dn (required)"]:::in
  bsi["epg_useg_block_statement object (match / scope / precedence)"]:::in
  sb["sub_block_statements map (for_each)"]:::in
  ip["ip_attributes map (for_each)"]:::in
  mac["mac_attributes map (for_each)"]:::in
  dns["dns_attributes map (for_each)"]:::in
  vm["vm_attributes map (for_each)"]:::in
  ad["ad_group_attributes map (for_each)"]:::in

  this["aci_epg_useg_block_statement.this (keystone, fvCrtrn)"]:::this
  rsb["aci_epg_useg_sub_block_statement.this (for_each, fvSCrtrn)"]:::this
  rip["aci_epg_useg_ip_attribute.this (for_each, fvIpAttr)"]:::this
  rmac["aci_epg_useg_mac_attribute.this (for_each, fvMacAttr)"]:::this
  rdns["aci_epg_useg_dns_attribute.this (for_each, fvDnsAttr)"]:::this
  rvm["aci_epg_useg_vm_attribute.this (for_each, fvVmAttr)"]:::this
  rad["aci_epg_useg_ad_group_attribute.this (for_each, fvIdGroupAttr)"]:::this

  oid["output: id (block statement DN)"]:::out
  osb["output: sub_block_statement_dns (map)"]:::out
  oattr["output: *_attribute_dns (maps)"]:::out

  epgdn --> this
  bsi --> this
  sb --> rsb
  ip --> rip
  mac --> rmac
  dns --> rdns
  vm --> rvm
  ad --> rad
  this --> rsb
  this --> rip
  this --> rmac
  this --> rdns
  this --> rvm
  this --> rad
  this --> oid
  rsb --> osb
  rip --> oattr
  rmac --> oattr
  rdns --> oattr
  rvm --> oattr
  rad --> oattr

  classDef this fill:#00BCEB,color:#fff,stroke:#00BCEB;
  classDef in fill:#f5f5f5,color:#333,stroke:#cccccc;
  classDef out fill:#eeeeff,color:#333,stroke:#9999ff;
```

**Resource inventory**

| Resource | Name | Cardinality | Role |
|---|---|---|---|
| `aci_epg_useg_block_statement` | `this` | 1 (keystone) | The uSeg block statement / classification root (`fvCrtrn`). |
| `aci_epg_useg_sub_block_statement` | `this` | 0..N (`for_each` over `sub_block_statements`) | Nested criteria groups (`fvSCrtrn`). |
| `aci_epg_useg_ip_attribute` | `this` | 0..N (`for_each` over `ip_attributes`) | IP-address matching criteria (`fvIpAttr`). |
| `aci_epg_useg_mac_attribute` | `this` | 0..N (`for_each` over `mac_attributes`) | MAC-address matching criteria (`fvMacAttr`). |
| `aci_epg_useg_dns_attribute` | `this` | 0..N (`for_each` over `dns_attributes`) | Domain-name matching criteria (`fvDnsAttr`). |
| `aci_epg_useg_vm_attribute` | `this` | 0..N (`for_each` over `vm_attributes`) | VMM-property matching criteria (`fvVmAttr`). |
| `aci_epg_useg_ad_group_attribute` | `this` | 0..N (`for_each` over `ad_group_attributes`) | AD identity-group matching criteria (`fvIdGroupAttr`). |

## ✅ Provider / Versions

| Requirement | Value |
|---|---|
| Terraform | `>= 1.3.0` (uses `optional()` object defaults) |
| Provider | `CiscoDevNet/aci ~> 2.20` |
| Provider block | **None in this module** — the caller configures and authenticates the provider (username/password, X.509 signature, or login domain) out of band. |
| Scope | Application-EPG-scoped — requires a parent `application_epg_dn`. |

**Schema notes that bite** (verified against the live provider schema):

- 🔒 **The block statement is a per-EPG singleton.** Its DN (`uni/.../epg-{name}/crtrn`) carries no
  user-supplied name segment — the schema's `name` attribute is a label only, and it does not distinguish
  multiple block statements, because an EPG has at most one.
- ⚠️ **Every resource in this module is wired through `parent_dn`.** None of the six `aci_epg_useg_*`
  resources exposes a legacy `tenant_dn` attribute; `parent_dn` is the only (and current) parent reference
  on all of them.
- ℹ️ **All six resources are migrated (plugin-framework).** `annotations` / `tags` are typed `{key, value}`
  lists, assigned with `=`, not HCL `block {}` stanzas.
- ⚠️ **Children can also nest under a sub-block statement.** The live schema allows
  `aci_epg_useg_vm_attribute` and `aci_epg_useg_sub_block_statement` to be created under either the block
  statement or another sub-block statement. This module wires every child's `parent_dn` to the top-level
  block statement for one coherent parent-addressing model; nesting an attribute under a specific sub-block
  is an advanced pattern left to direct resource use outside this module.
- ⚠️ **`use_epg_subnet` (`aci_epg_useg_ip_attribute`) is a `yes`/`no` string** under the hood; this module
  surfaces it as `bool` and renders the string form in `main.tf`.
- ℹ️ **`vm_attributes[*].type` values `custom-label` and `tag` expect a companion `category`** (and, for
  `custom-label`, a `label_name`) to be meaningful. The provider does not enforce that pairing at plan time
  — a mismatched combination only surfaces at apply.
- ℹ️ **No `relation_to_*` attributes here.** Unlike many migrated resources, none of these six carries a
  typed relation — `validate_relation_dn` plays no role; the only DN dependency is the required `parent_dn`
  chain, which fails at apply if the parent (the EPG, or for children, the block statement) does not exist.
- ⚠️ **The parent EPG must be attribute-based.** A block statement created under an EPG that is not marked
  `useg_epg = true` (the `aci_application_epg` uSeg flag) has no forwarding effect.

## 🔑 Required APIC Roles & Privileges

Scope the caller's APIC login to the least privilege this module needs:

- **Create / modify the block statement and its attributes/sub-blocks:** the `tenant-admin` role (or a
  custom role with **tenant-epg** write privilege), scoped to the tenant's own security domain.
- **Referenced parent EPG:** **read** on the Application EPG named by `application_epg_dn`.
- **VM attributes:** **read** on the VMM domain associated with the parent EPG, so APIC can resolve the
  selected VM property (name, guest OS, tag, and so on) against real endpoint inventory.

The module never sees a credential — authentication is a provider/caller concern supplied out of band (e.g.
`ACI_USERNAME` / `ACI_PASSWORD`, or `ACI_PRIVATE_KEY` / `ACI_CERT_NAME` for signature-based auth).

## Cisco ACI Prerequisites

- A reachable Cisco APIC (`ACI_URL`) whose version is compatible with the `~> 2.20` provider, with the
  provider configured and authenticated by the caller. In production, set `insecure = false` with proper CA
  trust — the provider's own default (`insecure = true`) is not a safe steady state.
- The parent Application EPG (`application_epg_dn`) already exists and is configured as attribute-based
  (microsegmented) — otherwise the block statement has no forwarding effect.
- For `vm_attributes` to match real endpoints, the EPG must already be associated with a VMM domain whose
  inventory exposes the selected `type`.
- For `ad_group_attributes` to resolve, the referenced identity-provider/AD-group integration must already
  be configured in the fabric.

## 📁 Module Structure

```
terraform-aci-epg-useg/
├── providers.tf     # terraform{} + required_providers (aci ~> 2.20); no provider block
├── variables.tf     # application_epg_dn + the block statement object + six typed child maps
├── main.tf          # aci_epg_useg_block_statement.this (keystone) + six for_each child resources
├── outputs.tf       # id (the block statement DN) first, then match and per-type child DN maps
├── README.md        # this document
├── SCOPE.md         # cross-module contract (scope, consumes/emits, roles, prerequisites)
├── LICENSE          # MIT
└── .gitignore       # canonical library ignore set
```

## ⚙️ Quick Start

```hcl
# The caller configures the provider (authentication is out of band).
provider "aci" {
  # username / password, or private_key + cert_name for signature auth;
  # url = "https://apic.example.com"; set insecure = false in production.
}

module "epg_useg" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-epg-useg.git?ref=v1.0.0"

  application_epg_dn = module.epg.id # from terraform-aci-application-epg (useg_epg = true)

  ip_attributes = {
    "web-host-1" = { name = "web-host-1", ip = "10.0.1.10" }
  }
}

output "block_statement_dn" {
  value = module.epg_useg.id
}
```

## 🔌 Cross-Module Contract

**Consumes**

| Input | Type | Typical source |
|---|---|---|
| `application_epg_dn` | string (DN) | terraform-aci-application-epg |
| `epg_useg_block_statement` | `object({...})` | caller (match/scope/precedence + metadata tail) |
| `sub_block_statements` | `map(object({...}))` | caller |
| `ip_attributes` | `map(object({...}))` | caller |
| `mac_attributes` | `map(object({...}))` | caller |
| `dns_attributes` | `map(object({...}))` | caller |
| `vm_attributes` | `map(object({...}))` | caller |
| `ad_group_attributes` | `map(object({...}))` | caller |

**Emits**

| Output | Description | Consumed by |
|---|---|---|
| `id` | Block statement DN (`uni/tn-{name}/ap-{name}/epg-{name}/crtrn`) — primary reference | audits; this module's own children |
| `match` | The block statement's top-level matching rule | composition / audit |
| `sub_block_statement_dns` | Map of sub-block key → sub-block DN | audits / downstream reference |
| `ip_attribute_dns` | Map of IP-attribute key → attribute DN | audits / downstream reference |
| `mac_attribute_dns` | Map of MAC-attribute key → attribute DN | audits / downstream reference |
| `dns_attribute_dns` | Map of DNS-attribute key → attribute DN | audits / downstream reference |
| `vm_attribute_dns` | Map of VM-attribute key → attribute DN | audits / downstream reference |
| `ad_group_attribute_dns` | Map of AD-group-attribute key → attribute DN | audits / downstream reference |

## 📚 Example Library

<details><summary><strong>1 · Minimal — a block statement with secure defaults</strong></summary>

```hcl
module "epg_useg" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-epg-useg.git?ref=v1.0.0"

  application_epg_dn = module.epg.id
}
```

> 💡 The minimal call creates only the block statement: `match = "any"` and `scope = "scope-bd"`. With no
> attribute maps populated, the EPG's microsegmentation criteria matches nothing yet — add at least one
> attribute to make it effective.
</details>

<details><summary><strong>2 · A single IP attribute</strong></summary>

```hcl
module "epg_useg" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-epg-useg.git?ref=v1.0.0"

  application_epg_dn = module.epg.id

  ip_attributes = {
    "web-host-1" = { name = "web-host-1", ip = "10.0.1.10" }
  }
}
```

> ℹ️ `ip_attributes` is a map keyed by a stable natural key — here the attribute name itself — so adding a
> second IP attribute later never disturbs this one's address in state.
</details>

<details><summary><strong>3 · Using a previously configured EPG subnet as the IP filter</strong></summary>

```hcl
module "epg_useg" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-epg-useg.git?ref=v1.0.0"

  application_epg_dn = module.epg.id

  ip_attributes = {
    "epg-subnet" = {
      name           = "epg-subnet"
      ip             = "0.0.0.0"
      use_epg_subnet = true
    }
  }
}
```

> ℹ️ `use_epg_subnet = true` tells APIC to match against the EPG's own configured subnet rather than the
> literal `ip` value — `ip` is still required by the schema but is not used for matching in this mode.
</details>

<details><summary><strong>4 · A MAC attribute</strong></summary>

```hcl
module "epg_useg" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-epg-useg.git?ref=v1.0.0"

  application_epg_dn = module.epg.id

  mac_attributes = {
    "printer-1" = { name = "printer-1", mac = "AA:BB:CC:DD:EE:01" }
  }
}
```

</details>

<details><summary><strong>5 · A DNS attribute (domain-name filter)</strong></summary>

```hcl
module "epg_useg" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-epg-useg.git?ref=v1.0.0"

  application_epg_dn = module.epg.id

  dns_attributes = {
    "internal-domain" = { name = "internal-domain", filter = "*.corp.example.com" }
  }
}
```

> ℹ️ `filter` is a domain-name pattern APIC matches DNS responses against to classify the resolved endpoint.
</details>

<details><summary><strong>6 · A VM attribute — match by VM name</strong></summary>

```hcl
module "epg_useg" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-epg-useg.git?ref=v1.0.0"

  application_epg_dn = module.epg.id

  vm_attributes = {
    "web-tier-vms" = {
      name     = "web-tier-vms"
      value    = "web-"
      type     = "vm-name"
      operator = "startsWith"
    }
  }
}
```

> 💡 `type = "vm-name"` and `operator = "startsWith"` are the defaults' near neighbor — this matches every
> VM whose name begins with `web-`.
</details>

<details><summary><strong>7 · A VM attribute — match by guest OS</strong></summary>

```hcl
module "epg_useg" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-epg-useg.git?ref=v1.0.0"

  application_epg_dn = module.epg.id

  vm_attributes = {
    "linux-guests" = {
      name  = "linux-guests"
      value = "Linux"
      type  = "guest-os"
    }
  }
}
```

> ℹ️ `operator` defaults to `"equals"` — this matches VMs whose guest-OS property exactly equals `"Linux"`.
</details>

<details><summary><strong>8 · A VM attribute — match by custom label</strong></summary>

```hcl
module "epg_useg" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-epg-useg.git?ref=v1.0.0"

  application_epg_dn = module.epg.id

  vm_attributes = {
    "tier-label" = {
      name       = "tier-label"
      type       = "custom-label"
      category   = "app-tier"
      label_name = "tier"
      value      = "frontend"
    }
  }
}
```

> ⚠️ `type = "custom-label"` expects both `category` and `label_name` to be set to be meaningful — the
> provider does not enforce that pairing at plan time, so a mismatched combination only surfaces at apply.
</details>

<details><summary><strong>9 · An AD group attribute</strong></summary>

```hcl
module "epg_useg" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-epg-useg.git?ref=v1.0.0"

  application_epg_dn = module.epg.id

  ad_group_attributes = {
    "finance-group" = {
      selector = "adepg/authsvr-corp-ad/grpcont/dom-corp.example.com/grp-finance-users"
    }
  }
}
```

> ℹ️ `selector` is a DN or expression identifying an Active Directory identity group — the referenced
> identity-provider integration must already be configured in the fabric.
</details>

<details><summary><strong>10 · A sub-block statement grouping several attributes</strong></summary>

```hcl
module "epg_useg" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-epg-useg.git?ref=v1.0.0"

  application_epg_dn = module.epg.id

  epg_useg_block_statement = { match = "any" }

  sub_block_statements = {
    "trusted-hosts" = { name = "trusted-hosts", match = "all" }
  }
}
```

> 💡 A sub-block statement groups a subset of criteria under its own `all`/`any` operator, nested inside
> the block statement's overall matching logic. This example creates the sub-block itself; attributes are
> still wired to the top-level block statement per this module's design (see Schema notes that bite).
</details>

<details><summary><strong>11 · Requiring all criteria to match (`match = "all"`)</strong></summary>

```hcl
module "epg_useg" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-epg-useg.git?ref=v1.0.0"

  application_epg_dn        = module.epg.id
  epg_useg_block_statement  = { match = "all" }

  ip_attributes = {
    "web-host-1" = { name = "web-host-1", ip = "10.0.1.10" }
  }
  vm_attributes = {
    "linux-guests" = { name = "linux-guests", value = "Linux", type = "guest-os" }
  }
}
```

> ⚠️ `match = "all"` narrows classification to endpoints that satisfy every configured attribute
> simultaneously — a deliberate tightening from the default `"any"`. With two attributes configured here, an
> endpoint must be both `10.0.1.10` and a Linux guest to match.
</details>

<details><summary><strong>12 · Widening scope to the VRF (`scope = "scope-vrf"`)</strong></summary>

```hcl
module "epg_useg" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-epg-useg.git?ref=v1.0.0"

  application_epg_dn       = module.epg.id
  epg_useg_block_statement = { scope = "scope-vrf" }

  ip_attributes = {
    "web-host-1" = { name = "web-host-1", ip = "10.0.1.10" }
  }
}
```

> ⚠️ `scope = "scope-vrf"` widens matching from the endpoint's own bridge domain (the default,
> `"scope-bd"`) to the whole VRF — a deliberate widening; keep the default unless the design specifically
> requires cross-BD matching.
</details>

<details><summary><strong>13 · User metadata via the annotations and tags lists</strong></summary>

```hcl
module "epg_useg" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-epg-useg.git?ref=v1.0.0"

  application_epg_dn = module.epg.id

  epg_useg_block_statement = {
    annotations = { "cost-center" = "CC-4021", "environment" = "production" }
    tags        = { "tier" = "gold" }
  }

  ip_attributes = {
    "web-host-1" = { name = "web-host-1", ip = "10.0.1.10" }
  }
}
```

> ℹ️ `annotations` and `tags` are given as ergonomic `{ key = value }` maps and rendered as the ACI
> `tagAnnotation` / `tagTag` `{key, value}` lists.
</details>

<details><summary><strong>14 · A fully-specified microsegmentation policy (multiple attribute types combined)</strong></summary>

```hcl
module "epg_useg" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-epg-useg.git?ref=v1.0.0"

  application_epg_dn = module.epg.id

  epg_useg_block_statement = {
    match       = "any"
    scope       = "scope-bd"
    description = "Microsegmentation criteria for the web tier"
  }

  ip_attributes = {
    "web-host-1" = { name = "web-host-1", ip = "10.0.1.10" }
    "web-host-2" = { name = "web-host-2", ip = "10.0.1.11" }
  }
  mac_attributes = {
    "printer-1" = { name = "printer-1", mac = "AA:BB:CC:DD:EE:01" }
  }
  vm_attributes = {
    "web-tier-vms" = {
      name     = "web-tier-vms"
      value    = "web-"
      type     = "vm-name"
      operator = "startsWith"
    }
  }
}
```

</details>

<details><summary><strong>15 · 🏗️ End-to-end composition — tenant → application profile → attribute-based EPG → uSeg criteria</strong></summary>

```hcl
provider "aci" {
  # configured + authenticated by the caller; insecure = false in production
}

# 1) The tenant — the root everything nests under.
module "tenant" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-tenant.git?ref=v1.0.0"
  tenant = { name = "core-prod", description = "Core production tenant" }
}

# 2) A VRF and a bridge domain for the microsegmented workloads to forward through.
module "vrf" {
  source    = "git::https://github.com/microsoftexpert/terraform-aci-vrf.git?ref=v1.0.0"
  tenant_dn = module.tenant.id
  vrf       = { name = "core-vrf" }
}

module "bridge_domain" {
  source        = "git::https://github.com/microsoftexpert/terraform-aci-bridge-domain.git?ref=v1.0.0"
  tenant_dn     = module.tenant.id
  bridge_domain = { name = "web-bd", relation_to_vrf = { vrf_name = module.vrf.name } }
  subnets       = { "10.0.1.1/24" = { ip = "10.0.1.1/24", preferred = true } }
}

# 3) An application profile, then an attribute-based (uSeg) EPG bound to the bridge domain.
module "ap" {
  source              = "git::https://github.com/microsoftexpert/terraform-aci-application-profile.git?ref=v1.0.0"
  tenant_dn           = module.tenant.id
  application_profile = { name = "web" }
}

module "epg" {
  source                 = "git::https://github.com/microsoftexpert/terraform-aci-application-epg.git?ref=v1.0.0"
  application_profile_dn = module.ap.id
  application_epg = {
    name     = "web-useg"
    useg_epg = true # marks the EPG attribute-based, required for uSeg criteria to have effect
    relation_to_bridge_domain = { bridge_domain_name = "web-bd" }
  }
}

# 4) This module: the uSeg block statement and its matching criteria.
module "epg_useg" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-epg-useg.git?ref=v1.0.0"

  application_epg_dn = module.epg.id

  ip_attributes = {
    "web-host-1" = { name = "web-host-1", ip = "10.0.1.10" }
    "web-host-2" = { name = "web-host-2", ip = "10.0.1.11" }
  }
  vm_attributes = {
    "web-tier-vms" = {
      name     = "web-tier-vms"
      value    = "web-"
      type     = "vm-name"
      operator = "startsWith"
    }
  }
}

output "block_statement_dn" { value = module.epg_useg.id }
```

> 🏗️ One tenant, VRF, bridge domain, application profile, and attribute-based EPG in; a fully-populated
> microsegmentation policy out. This module is the last mile of the composition — it turns a plain EPG
> marked `useg_epg = true` into one that actually classifies endpoints, by IP address and VM property alike.
</details>

## 📥 Inputs

| Name | Type | Required | Default | Description |
|---|---|:--:|---|---|
| `application_epg_dn` | `string` | ✅ | — | Parent Application EPG DN (`uni/tn-{name}/ap-{name}/epg-{name}`); wired to the block statement's `parent_dn`. |
| `epg_useg_block_statement` | `object({...})` | ➖ | `{}` | The block statement: match/scope/precedence and the metadata tail. |
| `sub_block_statements` | `map(object({...}))` | ➖ | `{}` | Nested criteria groups, keyed by a stable natural key. |
| `ip_attributes` | `map(object({...}))` | ➖ | `{}` | IP-address matching criteria, keyed by a stable natural key. |
| `mac_attributes` | `map(object({...}))` | ➖ | `{}` | MAC-address matching criteria, keyed by a stable natural key. |
| `dns_attributes` | `map(object({...}))` | ➖ | `{}` | Domain-name matching criteria, keyed by a stable natural key. |
| `vm_attributes` | `map(object({...}))` | ➖ | `{}` | VMM-property matching criteria, keyed by a stable natural key. |
| `ad_group_attributes` | `map(object({...}))` | ➖ | `{}` | AD identity-group matching criteria, keyed by a stable natural key. |

<details><summary><strong>Full input schema (from <code>variables.tf</code>)</strong></summary>

```hcl
variable "application_epg_dn" {
  type = string
  # validation: must match ^uni/tn-[^/]+/ap-[^/]+/epg-[^/]+$ (an Application EPG DN)
}

variable "epg_useg_block_statement" {
  type = object({
    name        = optional(string, null)                     # Optional label; not part of the DN (fvCrtrn is a per-EPG singleton).
    match       = optional(string, "any")                     # all | any.
    scope       = optional(string, "scope-bd")                # scope-bd | scope-vrf.
    precedence  = optional(string, null)                      # Optional precedence marker (ACI 4.1(1i)+).
    annotation  = optional(string, "orchestrator:terraform")
    name_alias  = optional(string, null)
    description = optional(string, null)
    owner_key   = optional(string, null)
    owner_tag   = optional(string, null)
    annotations = optional(map(string), {})
    tags        = optional(map(string), {})
  })
  default = {}
  # validations: optional name length/charset; match and scope enums
}

variable "sub_block_statements" {
  type = map(object({
    name        = string                                      # REQUIRED. 1-64 chars.
    match       = optional(string, "any")                      # all | any.
    annotation  = optional(string, "orchestrator:terraform")
    name_alias  = optional(string, null)
    description = optional(string, null)
    owner_key   = optional(string, null)
    owner_tag   = optional(string, null)
    annotations = optional(map(string), {})
    tags        = optional(map(string), {})
  }))
  default = {}
  # validations: name length/charset; match enum
}

variable "ip_attributes" {
  type = map(object({
    name           = string                                     # REQUIRED. 1-64 chars.
    ip             = string                                     # REQUIRED. Device IP address.
    use_epg_subnet = optional(bool, false)                      # Use the EPG's own subnet instead of `ip`.
    annotation     = optional(string, "orchestrator:terraform")
    name_alias     = optional(string, null)
    description    = optional(string, null)
    owner_key      = optional(string, null)
    owner_tag      = optional(string, null)
    annotations    = optional(map(string), {})
    tags           = optional(map(string), {})
  }))
  default = {}
  # validations: name length/charset
}

variable "mac_attributes" {
  type = map(object({
    name        = string                                       # REQUIRED. 1-64 chars.
    mac         = string                                       # REQUIRED. MAC address.
    annotation  = optional(string, "orchestrator:terraform")
    name_alias  = optional(string, null)
    description = optional(string, null)
    owner_key   = optional(string, null)
    owner_tag   = optional(string, null)
    annotations = optional(map(string), {})
    tags        = optional(map(string), {})
  }))
  default = {}
  # validations: name length/charset
}

variable "dns_attributes" {
  type = map(object({
    name        = string                                       # REQUIRED. 1-64 chars.
    filter      = optional(string, null)                       # Domain name filter.
    annotation  = optional(string, "orchestrator:terraform")
    name_alias  = optional(string, null)
    description = optional(string, null)
    owner_key   = optional(string, null)
    owner_tag   = optional(string, null)
    annotations = optional(map(string), {})
    tags        = optional(map(string), {})
  }))
  default = {}
  # validations: name length/charset
}

variable "vm_attributes" {
  type = map(object({
    name        = string                                       # REQUIRED. 1-64 chars.
    value       = string                                       # REQUIRED.
    type        = optional(string, "vm-name")                  # custom-label | domain | guest-os | hv | rootContName | tag | vm | vm-folder | vm-name | vmfolder-path | vnic.
    operator    = optional(string, "equals")                    # contains | endsWith | equals | notEquals | startsWith.
    category    = optional(string, null)                        # Required companion when type = custom-label or tag.
    label_name  = optional(string, null)                        # Required companion when type = custom-label.
    annotation  = optional(string, "orchestrator:terraform")
    name_alias  = optional(string, null)
    description = optional(string, null)
    owner_key   = optional(string, null)
    owner_tag   = optional(string, null)
    annotations = optional(map(string), {})
    tags        = optional(map(string), {})
  }))
  default = {}
  # validations: name length/charset; type and operator enums
}

variable "ad_group_attributes" {
  type = map(object({
    name        = optional(string, null)                        # Optional label; not part of the DN.
    selector    = string                                        # REQUIRED. DN or expression selecting an identity group.
    annotation  = optional(string, "orchestrator:terraform")
    name_alias  = optional(string, null)
    description = optional(string, null)
    owner_key   = optional(string, null)
    owner_tag   = optional(string, null)
    annotations = optional(map(string), {})
    tags        = optional(map(string), {})
  }))
  default = {}
  # validations: selector non-empty; optional name length/charset
}
```

</details>

## 🧾 Outputs

| Output | Description | Notes |
|---|---|---|
| `id` | Block statement Distinguished Name (`uni/tn-{name}/ap-{name}/epg-{name}/crtrn`) | Primary cross-module reference. |
| `match` | The block statement's top-level matching rule | For composition / audit. |
| `sub_block_statement_dns` | Map of sub-block key → sub-block DN | For downstream reference / audit. |
| `ip_attribute_dns` | Map of IP-attribute key → attribute DN | For downstream reference / audit. |
| `mac_attribute_dns` | Map of MAC-attribute key → attribute DN | For downstream reference / audit. |
| `dns_attribute_dns` | Map of DNS-attribute key → attribute DN | For downstream reference / audit. |
| `vm_attribute_dns` | Map of VM-attribute key → attribute DN | For downstream reference / audit. |
| `ad_group_attribute_dns` | Map of AD-group-attribute key → attribute DN | For downstream reference / audit. |

## 🧠 Architecture Notes

- **One keystone, six child types.** `aci_epg_useg_block_statement.this` is the keystone; each of the six
  attribute/sub-block resource types is iterated with `for_each` over its own typed map, because every one
  of them is meaningless without the block statement they classify under.
- **Every child wired to the top-level block statement.** All six child resource types take
  `parent_dn = aci_epg_useg_block_statement.this.id` — even though the live schema allows VM attributes and
  sub-block statements to nest under a sub-block instead, this module keeps a single, coherent
  parent-addressing model rather than supporting arbitrary nesting depth.
- **Parent wired through `parent_dn` everywhere.** None of the seven resources in this module exposes a
  legacy `tenant_dn` attribute; `parent_dn` is the only parent reference on all of them.
- **Migrated (plugin-framework) shape throughout.** `annotations` / `tags` are typed `{key, value}` lists on
  every resource, accepted here as `{key = value}` maps and converted to the provider's list shape —
  ergonomic for callers, faithful to the schema for the provider.
- **Boolean ergonomics.** `ip_attributes[*].use_epg_subnet` is surfaced as Terraform `bool` and rendered to
  the provider's `"yes"`/`"no"` string in `main.tf`.
- **Stable `for_each` keys.** Every child map is keyed by a stable natural key (the attribute/sub-block
  name), so inserting or removing one criterion never disturbs another's address in state, unlike a
  `count`-indexed list.
- **Null-when-empty for lists.** `annotations` / `tags` are passed as `null` (not an empty list) when a
  caller supplies none, on every resource, so the module never fights provider-computed state.
- **Secure by omission.** The minimal call creates only the block statement with `match = "any"` and
  `scope = "scope-bd"` — with no attribute maps populated, the criteria matches nothing until the caller
  deliberately adds one.

## 🧱 Design Principles

| Concern | Secure default | How to opt out (deliberately) |
|---|---|---|
| `epg_useg_block_statement.match` | `any` — broadest combination logic; with no attributes configured, matches nothing | Set `"all"` to require every configured attribute to match simultaneously (tighter, not looser). |
| `epg_useg_block_statement.scope` | `scope-bd` — matching confined to the endpoint's own bridge domain | Set `"scope-vrf"` explicitly to widen matching across the whole VRF. |
| `ip_attributes[*].use_epg_subnet` | `false` — matches the literal `ip` value | Set `true` to match against the EPG's own configured subnet instead. |
| `vm_attributes[*].operator` | `equals` — exact match | Use `contains` / `startsWith` / `endsWith` / `notEquals` for broader or inverted matching. |
| `*.annotation` | `orchestrator:terraform` — Terraform-managed objects stay identifiable in APIC | Extend the marker (e.g. add a team suffix); do not blank it. |
| `annotations` / `tags` | `{}` — no user metadata managed, no spurious diffs | Populate the maps explicitly on the resource in question. |
| Transport (provider) | This suite instructs callers to set `insecure = false` with CA trust | The provider default is `insecure = true`; do not keep it as a steady state. |
| Secrets | None accepted or emitted | n/a — this module carries no secret material; credentials are provider config. |

## 🚀 Runbook

```bash
# From the module directory (offline, no credentials, no backend):
terraform init -backend=false
terraform validate
terraform fmt -check
```

- Pin the module by immutable tag: `?ref=v1.0.0` — never a branch.
- This module is plan-only from the library's perspective. A human runs `terraform plan` / `apply` against a
  sub-production APIC from their own pipeline, with a login scoped to the permissions above. No cloud apply
  happens here.

## 🧪 Testing

The offline proof gate for this module:

- ✅ `terraform validate` — parses the module, resolves the block-statement and six child map object types,
  runs the name/enum validations, and confirms every argument exists in the provider schema.
- ✅ `terraform fmt -check` — canonical formatting.
- ⛔ **Not exercised offline** (only a real `plan` / `apply` against an APIC covers these): APIC-side
  name-collision checks, resolution of `vm_attributes` against real VMM inventory, resolution of
  `ad_group_attributes[*].selector` against a configured identity provider, and the computed DNs returned as
  `id` and every `*_dns` output.

## 💬 Example Output

```text
$ terraform output
id                      = "uni/tn-core-prod/ap-web/epg-web-useg/crtrn"
match                   = "any"
sub_block_statement_dns = {}
ip_attribute_dns = {
  "web-host-1" = "uni/tn-core-prod/ap-web/epg-web-useg/crtrn/ipattr-web-host-1"
  "web-host-2" = "uni/tn-core-prod/ap-web/epg-web-useg/crtrn/ipattr-web-host-2"
}
mac_attribute_dns      = {}
dns_attribute_dns      = {}
vm_attribute_dns = {
  "web-tier-vms" = "uni/tn-core-prod/ap-web/epg-web-useg/crtrn/vmattr-web-tier-vms"
}
ad_group_attribute_dns = {}
```

## 🔍 Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| `application_epg_dn must be an Application EPG DN of the form uni/tn-{tenant}/ap-{profile}/epg-{name}` | The DN passed in doesn't match an EPG DN shape | Pass `module.epg.id` from an `aci_application_epg`-backed module, not a tenant or profile DN. |
| `... must be 1-64 characters` (any attribute/sub-block name) | Name is empty or too long | Use a 1-64 character name. |
| `... may contain only letters, digits, and the characters _ . : -` | Name has spaces or unsupported characters | Remove spaces/special characters (ACI naming rules). |
| `epg_useg_block_statement.match must be one of: all, any` (or similar enum error) | A field is outside its closed enum | Use one of the documented values for that field. |
| Endpoints aren't classified into the EPG despite matching attributes | Parent EPG is not attribute-based | Set `useg_epg = true` on the `aci_application_epg` resource/module. |
| A VM attribute never matches | The EPG's VMM domain association doesn't expose the selected `type`, or `operator`/`value` doesn't match real inventory | Confirm the domain association and the exact property value in the VMM inventory. |
| A custom-label VM attribute is silently ignored | `category` / `label_name` weren't set alongside `type = "custom-label"` | Set both `category` and `label_name` — the provider does not validate the pairing at plan time. |
| `Post ... 401` / authentication error | Provider not configured or wrong credentials | Configure the `aci` provider with valid credentials and `url`; prefer signature auth for automation. |

## 🔗 Related Docs

- Cisco ACI provider — [`aci_epg_useg_block_statement`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/epg_useg_block_statement)
- Cisco ACI provider — [`aci_epg_useg_sub_block_statement`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/epg_useg_sub_block_statement)
- Cisco ACI provider — [`aci_epg_useg_ip_attribute`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/epg_useg_ip_attribute)
- Cisco ACI provider — [`aci_epg_useg_mac_attribute`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/epg_useg_mac_attribute)
- Cisco ACI provider — [`aci_epg_useg_dns_attribute`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/epg_useg_dns_attribute)
- Cisco ACI provider — [`aci_epg_useg_vm_attribute`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/epg_useg_vm_attribute)
- Cisco ACI provider — [`aci_epg_useg_ad_group_attribute`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/epg_useg_ad_group_attribute)
- Cisco ACI provider — [provider configuration & authentication](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs)
- Cisco APIC object model — classes `fvCrtrn`, `fvSCrtrn`, `fvIpAttr`, `fvMacAttr`, `fvDnsAttr`, `fvVmAttr`, `fvIdGroupAttr`.
- Sibling modules: `terraform-aci-tenant`, `terraform-aci-application-profile`, `terraform-aci-application-epg`, `terraform-aci-vmm-domain`, `terraform-aci-bridge-domain`.
- This module's `SCOPE.md` — the cross-module contract.

---

> 💙 *"Infrastructure as Code should be standardized, consistent, and secure."*
