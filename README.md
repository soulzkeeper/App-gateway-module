# Introduction
This Terraform module deploys an Azure Application Gateway (v2), a Layer 7 web traffic load balancer that provides URL-based routing, TLS termination, autoscaling, zone redundancy, and optional Web Application Firewall (WAF) protection for your HTTP/HTTPS applications.

The named blocks of an Application Gateway are interdependent: listeners reference frontend ports and IP configurations, routing rules reference listeners and backend pools, and so on. Names supplied in one variable must match the names referenced in another.

# Getting Started
To use this module, include it in your Terraform configuration:

# Example Usage

```terraform
module "application_gateway" {
  source = "git::https://dev.azure.com/#{ADO_org}/#{ADO_project}/_git/az-tf-application-gateway"

  name                = "example-appgw"
  resource_group_name = "example-rg"
  location            = "East US"
  enable_http2        = true
  zones               = ["1", "2", "3"]

  sku = {
    name = "Standard_v2"
    tier = "Standard_v2"
  }

  autoscale_configuration = {
    min_capacity = 2
    max_capacity = 10
  }

  gateway_ip_configurations = [
    {
      name      = "gateway-ip-config"
      subnet_id = "<application-gateway-subnet-id>"
    }
  ]

  frontend_ports = [
    { name = "port-80", port = 80 },
    { name = "port-443", port = 443 }
  ]

  frontend_ip_configurations = [
    {
      name                 = "public-frontend"
      public_ip_address_id = "<public-ip-id>"
    }
  ]

  backend_address_pools = [
    {
      name  = "app-backend-pool"
      fqdns = ["app.internal.example.com"]
    }
  ]

  backend_http_settings = [
    {
      name                  = "https-settings"
      cookie_based_affinity = "Disabled"
      port                  = 443
      protocol              = "Https"
      request_timeout       = 30
      probe_name            = "app-probe"
    }
  ]

  http_listeners = [
    {
      name                           = "https-listener"
      frontend_ip_configuration_name = "public-frontend"
      frontend_port_name             = "port-443"
      protocol                       = "Https"
      ssl_certificate_name           = "app-cert"
    }
  ]

  ssl_certificates = [
    {
      name                = "app-cert"
      key_vault_secret_id = "<key-vault-cert-secret-id>"
    }
  ]

  probes = [
    {
      name                = "app-probe"
      protocol            = "Https"
      path                = "/health"
      host                = "app.internal.example.com"
      interval            = 30
      timeout             = 30
      unhealthy_threshold = 3
      match = {
        status_code = ["200-399"]
      }
    }
  ]

  request_routing_rules = [
    {
      name                       = "https-rule"
      rule_type                  = "Basic"
      http_listener_name         = "https-listener"
      backend_address_pool_name  = "app-backend-pool"
      backend_http_settings_name = "https-settings"
      priority                   = 100
    }
  ]

  identity = {
    type         = "UserAssigned"
    identity_ids = ["<user-assigned-identity-id>"]
  }

  tags = {
    Environment   = "Development"
    TerraformRepo = "<repo-name>"
  }
}
```

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|----------|
| name | The Application Gateway name | `string` | n/a | yes |
| resource_group_name | The resource group name | `string` | n/a | yes |
| location | The Azure region | `string` | n/a | yes |
| sku | SKU block (name, tier, optional capacity) | `object` | n/a | yes |
| autoscale_configuration | Autoscale block (min/max capacity); when set, sku.capacity is ignored | `object` | `null` | no |
| zones | Availability zones (v2 only) | `list(string)` | `null` | no |
| enable_http2 | Enable HTTP/2 | `bool` | `false` | no |
| firewall_policy_id | WAF policy ID to associate | `string` | `null` | no |
| force_firewall_policy_association | Force association of the firewall policy | `bool` | `false` | no |
| identity | Managed identity block (required for Key Vault certs) | `object` | `null` | no |
| gateway_ip_configurations | Gateway IP configs referencing the AppGw subnet | `list(object)` | n/a | yes |
| frontend_ports | Frontend ports | `list(object)` | n/a | yes |
| frontend_ip_configurations | Frontend IP configs (public and/or private) | `list(object)` | n/a | yes |
| backend_address_pools | Backend address pools | `list(object)` | n/a | yes |
| backend_http_settings | Backend HTTP settings collections | `list(object)` | n/a | yes |
| http_listeners | HTTP/HTTPS listeners | `list(object)` | n/a | yes |
| request_routing_rules | Routing rules (priority required for v2) | `list(object)` | n/a | yes |
| probes | Health probes | `list(object)` | `[]` | no |
| ssl_certificates | SSL certificates (PFX or Key Vault) | `list(object)` | `[]` | no |
| trusted_root_certificates | Trusted root certs for end-to-end TLS | `list(object)` | `[]` | no |
| redirect_configurations | Redirect configurations | `list(object)` | `[]` | no |
| url_path_maps | URL path maps for path-based routing | `list(object)` | `[]` | no |
| rewrite_rule_sets | Rewrite rule sets (v2 only) | `list(object)` | `[]` | no |
| ssl_policy | SSL policy (Predefined or Custom) | `object` | `null` | no |
| waf_configuration | Inline WAF configuration (WAF_v2 tier) | `object` | `null` | no |
| tags | Resource tags | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
|------|-------------|
| id | The Application Gateway resource ID |
| name | The Application Gateway name |
| backend_address_pool_ids | Map of backend pool names to IDs |
| frontend_ip_configuration_ids | Map of frontend IP config names to IDs |
| http_listener_ids | Map of listener names to IDs |
| request_routing_rule_ids | Map of routing rule names to IDs |
| identity | The managed identity block (principal ID) |

## Notes

- **SKU**: This module targets the v2 SKUs (`Standard_v2`, `WAF_v2`). Set either `sku.capacity` (fixed instance count) **or** `autoscale_configuration` — not both. When `autoscale_configuration` is set, `capacity` is automatically omitted.
- **Routing rule priority**: For v2 SKUs, every `request_routing_rule` must have a unique `priority` (1–20000). Omitting it will fail at apply.
- **Key Vault certificates**: Using `key_vault_secret_id` on an SSL certificate requires a `UserAssigned` `identity` with get access to the Key Vault secret, and the Key Vault must have soft delete enabled.
- **WAF**: Use either the inline `waf_configuration` block (legacy) or the newer `firewall_policy_id` association. Prefer `firewall_policy_id` for new deployments; both require the `WAF_v2` tier.
- **Cross-references**: The string names you give in `frontend_ports`, `backend_address_pools`, `http_listeners`, etc. must match exactly where they are referenced in other blocks (e.g. `request_routing_rules[].http_listener_name`). Mismatches surface as validation errors at plan/apply time.
