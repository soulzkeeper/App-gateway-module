variable "name" {
  description = "(Required) The name of the Application Gateway. Changing this forces a new resource to be created."
  type        = string
}

variable "resource_group_name" {
  description = "(Required) The name of the resource group in which to create the Application Gateway. Changing this forces a new resource to be created."
  type        = string
}

variable "location" {
  description = "(Required) The Azure region where the Application Gateway should exist. Changing this forces a new resource to be created."
  type        = string
}

variable "sku" {
  description = "(Required) The SKU of the Application Gateway. name and tier should be one of Standard_v2 or WAF_v2. capacity is required only when autoscale_configuration is not set (1-125)."
  type = object({
    name     = string
    tier     = string
    capacity = optional(number)
  })

  validation {
    condition     = contains(["Standard_v2", "WAF_v2"], var.sku.name)
    error_message = "sku.name must be either Standard_v2 or WAF_v2."
  }
}

variable "autoscale_configuration" {
  description = "(Optional) Autoscale configuration for v2 SKUs. min_capacity is 0-100, max_capacity is 2-125. When set, sku.capacity is ignored."
  type = object({
    min_capacity = number
    max_capacity = number
  })
  default = null
}

variable "zones" {
  description = "(Optional) A list of Availability Zones to spread the Application Gateway over. Only supported for v2 SKUs."
  type        = list(string)
  default     = null
}

variable "enable_http2" {
  description = "(Optional) Whether HTTP2 is enabled on the Application Gateway. Defaults to false."
  type        = bool
  default     = false
}

variable "firewall_policy_id" {
  description = "(Optional) The ID of a Web Application Firewall Policy to associate with the Application Gateway."
  type        = string
  default     = null
}

variable "force_firewall_policy_association" {
  description = "(Optional) Whether to associate the Firewall Policy even when there are listener-specific policies. Defaults to false."
  type        = bool
  default     = false
}

variable "tags" {
  description = "(Optional) A mapping of tags to assign to the resource."
  type        = map(string)
  default     = {}
}

variable "identity" {
  description = "(Optional) Managed identity block. Required as a UserAssigned identity when using Key Vault SSL certificates."
  type = object({
    type         = string
    identity_ids = optional(list(string))
  })
  default = null
}

variable "gateway_ip_configurations" {
  description = "(Required) One or more gateway IP configurations. Each must reference the dedicated Application Gateway subnet."
  type = list(object({
    name      = string
    subnet_id = string
  }))
}

variable "frontend_ports" {
  description = "(Required) One or more frontend ports."
  type = list(object({
    name = string
    port = number
  }))
}

variable "frontend_ip_configurations" {
  description = "(Required) One or more frontend IP configurations. Supply a public_ip_address_id for public frontends or subnet_id + private_ip_address for private frontends."
  type = list(object({
    name                          = string
    public_ip_address_id          = optional(string)
    private_ip_address            = optional(string)
    private_ip_address_allocation = optional(string)
    subnet_id                     = optional(string)
  }))
}

variable "backend_address_pools" {
  description = "(Required) One or more backend address pools, defined by FQDNs and/or IP addresses."
  type = list(object({
    name         = string
    fqdns        = optional(list(string))
    ip_addresses = optional(list(string))
  }))
}

variable "backend_http_settings" {
  description = "(Required) One or more backend HTTP settings collections."
  type = list(object({
    name                                = string
    cookie_based_affinity               = optional(string, "Disabled")
    affinity_cookie_name                = optional(string)
    path                                = optional(string)
    port                                = number
    protocol                            = string
    request_timeout                     = optional(number, 30)
    probe_name                          = optional(string)
    host_name                           = optional(string)
    pick_host_name_from_backend_address = optional(bool, false)
    trusted_root_certificate_names      = optional(list(string))
    connection_draining = optional(object({
      enabled           = bool
      drain_timeout_sec = number
    }))
  }))
}

variable "http_listeners" {
  description = "(Required) One or more HTTP listeners."
  type = list(object({
    name                           = string
    frontend_ip_configuration_name = string
    frontend_port_name             = string
    protocol                       = string
    host_name                      = optional(string)
    host_names                     = optional(list(string))
    ssl_certificate_name           = optional(string)
    ssl_profile_name               = optional(string)
    firewall_policy_id             = optional(string)
    require_sni                    = optional(bool, false)
  }))
}

variable "request_routing_rules" {
  description = "(Required) One or more request routing rules. priority is required for v2 SKUs and must be unique (1-20000)."
  type = list(object({
    name                        = string
    rule_type                   = string
    http_listener_name          = string
    priority                    = number
    backend_address_pool_name   = optional(string)
    backend_http_settings_name  = optional(string)
    redirect_configuration_name = optional(string)
    rewrite_rule_set_name       = optional(string)
    url_path_map_name           = optional(string)
  }))
}

variable "probes" {
  description = "(Optional) One or more health probes."
  type = list(object({
    name                                      = string
    protocol                                  = string
    path                                      = string
    interval                                  = number
    timeout                                   = number
    unhealthy_threshold                       = number
    host                                      = optional(string)
    port                                      = optional(number)
    pick_host_name_from_backend_http_settings = optional(bool, false)
    minimum_servers                           = optional(number)
    match = optional(object({
      body        = optional(string)
      status_code = optional(list(string))
    }))
  }))
  default = []
}

variable "ssl_certificates" {
  description = "(Optional) One or more SSL certificates. Provide data + password for a PFX, or key_vault_secret_id for a Key Vault certificate (requires a UserAssigned identity)."
  type = list(object({
    name                = string
    data                = optional(string)
    password            = optional(string)
    key_vault_secret_id = optional(string)
  }))
  default = []
}

variable "trusted_root_certificates" {
  description = "(Optional) One or more trusted root certificates for end-to-end TLS to backends using self-signed or private CA certificates."
  type = list(object({
    name                = string
    data                = optional(string)
    key_vault_secret_id = optional(string)
  }))
  default = []
}

variable "redirect_configurations" {
  description = "(Optional) One or more redirect configurations (e.g. HTTP to HTTPS)."
  type = list(object({
    name                 = string
    redirect_type        = string
    target_listener_name = optional(string)
    target_url           = optional(string)
    include_path         = optional(bool, true)
    include_query_string = optional(bool, true)
  }))
  default = []
}

variable "url_path_maps" {
  description = "(Optional) One or more URL path maps for path-based routing."
  type = list(object({
    name                                = string
    default_backend_address_pool_name   = optional(string)
    default_backend_http_settings_name  = optional(string)
    default_redirect_configuration_name = optional(string)
    default_rewrite_rule_set_name       = optional(string)
    path_rules = list(object({
      name                        = string
      paths                       = list(string)
      backend_address_pool_name   = optional(string)
      backend_http_settings_name  = optional(string)
      redirect_configuration_name = optional(string)
      rewrite_rule_set_name       = optional(string)
    }))
  }))
  default = []
}

variable "rewrite_rule_sets" {
  description = "(Optional) One or more rewrite rule sets. Only valid for v2 SKUs."
  type = list(object({
    name = string
    rewrite_rules = list(object({
      name          = string
      rule_sequence = number
      conditions = optional(list(object({
        variable    = string
        pattern     = string
        ignore_case = optional(bool, false)
        negate      = optional(bool, false)
      })), [])
      request_header_configurations = optional(list(object({
        header_name  = string
        header_value = string
      })), [])
      response_header_configurations = optional(list(object({
        header_name  = string
        header_value = string
      })), [])
    }))
  }))
  default = []
}

variable "ssl_policy" {
  description = "(Optional) SSL policy block. Use a Predefined policy_name or a Custom policy with cipher_suites and min_protocol_version."
  type = object({
    policy_type          = optional(string, "Predefined")
    policy_name          = optional(string, "AppGwSslPolicy20170401S")
    min_protocol_version = optional(string)
    cipher_suites        = optional(list(string))
    disabled_protocols   = optional(list(string))
  })
  default = null
}

variable "waf_configuration" {
  description = "(Optional) WAF configuration block. Only applies to the WAF_v2 tier when not using a separate firewall_policy_id."
  type = object({
    enabled                  = bool
    firewall_mode            = string
    rule_set_type            = optional(string, "OWASP")
    rule_set_version         = string
    file_upload_limit_mb     = optional(number, 100)
    request_body_check       = optional(bool, true)
    max_request_body_size_kb = optional(number, 128)
  })
  default = null
}
