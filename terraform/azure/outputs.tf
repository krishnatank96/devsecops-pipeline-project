# Outputs printed after `terraform apply`.

output "resource_group_name" {
  description = "Resource group that holds everything"
  value       = azurerm_resource_group.rg.name
}

output "acr_login_server" {
  description = "Docker registry URL, e.g. acrdevsecopskrishna.azurecr.io"
  value       = azurerm_container_registry.acr.login_server
}

output "aks_cluster_name" {
  description = "AKS cluster name"
  value       = azurerm_kubernetes_cluster.aks.name
}

output "connect_command" {
  description = "Command to connect kubectl to this AKS cluster"
  value       = "az aks get-credentials --resource-group ${azurerm_resource_group.rg.name} --name ${azurerm_kubernetes_cluster.aks.name}"
}
