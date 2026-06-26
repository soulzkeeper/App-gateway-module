output "id" {
  description = "The ID of the Application Gateway."
  value       = azurerm_application_gateway.app_gateway.id
}

output "name" {
  description = "The name of the Application Gateway."
  value       = azurerm_application_gateway.app_gateway.name
}

output "backend_address_pool_ids" {
  description = "A map of backend address pool names to their resource IDs."
  value       = { for pool in azurerm_application_gateway.app_gateway.backend_address_pool : pool.name => pool.id }
}

output "frontend_ip_configuration_ids" {
  description = "A map of frontend IP configuration names to their resource IDs."
  value       = { for fe in azurerm_application_gateway.app_gateway.frontend_ip_configuration : fe.name => fe.id }
}

output "http_listener_ids" {
  description = "A map of HTTP listener names to their resource IDs."
  value       = { for listener in azurerm_application_gateway.app_gateway.http_listener : listener.name => listener.id }
}

output "request_routing_rule_ids" {
  description = "A map of request routing rule names to their resource IDs."
  value       = { for rule in azurerm_application_gateway.app_gateway.request_routing_rule : rule.name => rule.id }
}

output "identity" {
  description = "The managed identity block of the Application Gateway, including the principal_id when SystemAssigned is used."
  value       = azurerm_application_gateway.app_gateway.identity
}
