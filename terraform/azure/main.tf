# ============================================================
# Terraform - Azure infrastructure for the DevSecOps project
#
# Creates:
#   1. Resource Group        - container for all resources
#   2. Container Registry    - private Docker image registry (ACR)
#   3. AKS Cluster           - managed Kubernetes
#   4. Role assignment       - lets AKS pull images from ACR
#
# Usage:
#   az login
#   terraform init
#   terraform plan
#   terraform apply
#   terraform destroy     <-- IMPORTANT: delete after practice
#                             so Azure does not keep charging you.
# ============================================================

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.100"
    }
  }
}

provider "azurerm" {
  features {}
}

# ---------- 1. Resource Group ----------
resource "azurerm_resource_group" "rg" {
  name     = var.resource_group_name
  location = var.location

  tags = {
    project     = "devsecops-pipeline"
    environment = "dev"
    managed_by  = "terraform"
  }
}

# ---------- 2. Azure Container Registry (ACR) ----------
# Private registry for our Docker images (alternative to Docker Hub).
resource "azurerm_container_registry" "acr" {
  name                = var.acr_name
  resource_group_name = azurerm_resource_group.rg.name
  location            = azurerm_resource_group.rg.location
  sku                 = "Basic"   # cheapest tier, fine for learning
  admin_enabled       = false     # use Azure AD auth, not admin password

  tags = {
    project     = "devsecops-pipeline"
    environment = "dev"
  }
}

# ---------- 3. AKS Cluster ----------
resource "azurerm_kubernetes_cluster" "aks" {
  name                = var.aks_cluster_name
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  dns_prefix          = var.aks_cluster_name

  default_node_pool {
    name       = "default"
    node_count = var.node_count
    vm_size    = var.node_vm_size
  }

  # System-assigned managed identity: Azure manages credentials
  # for the cluster, no passwords to store.
  identity {
    type = "SystemAssigned"
  }

  tags = {
    project     = "devsecops-pipeline"
    environment = "dev"
  }
}

# ---------- 4. Let AKS pull images from ACR ----------
# Without this, pods fail with ImagePullBackOff.
resource "azurerm_role_assignment" "aks_acr_pull" {
  scope                = azurerm_container_registry.acr.id
  role_definition_name = "AcrPull"
  principal_id         = azurerm_kubernetes_cluster.aks.kubelet_identity[0].object_id
}
