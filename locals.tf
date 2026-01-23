locals {
  common_tags = {
    owner       = "GA-Synapse"
    portfolio   = "sgss"
    managedBy   = "terraform"
  }
  # Base name used in resource naming; combines your env prefix and a short random suffix
  basename      = "var.prefix"
  # A variant without hyphens for resources that disallow dashes
  safe_basename = replace(var.prefix, "-", "")

  # Single RG model — one resource group per environment
  synapse_rg_name = try(keys(var.resource_groups)[0], "")
  key_vault_name = lower("synapsesgss-${var.environment_code}-kv01")
}