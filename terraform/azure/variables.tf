# Input variables. Override in terraform.tfvars or with -var flags.

variable "resource_group_name" {
  description = "Name of the Azure Resource Group"
  type        = string
  default     = "rg-devsecops-dev"
}

variable "location" {
  description = "Azure region (Central India is closest to Jaipur)"
  type        = string
  default     = "centralindia"
}

variable "acr_name" {
  description = "Azure Container Registry name. Must be globally unique, lowercase letters/numbers only."
  type        = string
  default     = "acrdevsecopskrishna"
}

variable "aks_cluster_name" {
  description = "Name of the AKS cluster"
  type        = string
  default     = "aks-devsecops-dev"
}

variable "node_count" {
  description = "Number of nodes in the default node pool (1 is enough for learning, saves cost)"
  type        = number
  default     = 1
}

variable "node_vm_size" {
  description = "VM size for AKS nodes (small/cheap size for learning)"
  type        = string
  default     = "Standard_B2s"
}
