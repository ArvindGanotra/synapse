resource "azurerm_resource_group" "rg" {
  for_each = var.resource_groups

  name     = each.key
  location = each.value.location
  tags     = merge(local.common_tags, coalesce(each.value.tags, {}))
}
/*
#Use this code if you are sure there is on tfcars file for every environment
resource "azurerm_resource_group" "rg" {
  name     = local.synapse_rg_name
  location = var.location
  tags     = local.common_tags
}

BUT this requires:

local.synapse_rg_name = keys(var.resource_groups)[0]
And no per-RG tags in tfvars
And no second RG ever added in the future

It’s cleaner only if the structure is stable long‑term.
for_each block:

Works for 1 RG
Works for 10 RGs
Has no performance penalty
Avoids refactoring later
Keeps your design consistent with AVM patterns
Matches multi‑env DIB customer deployments
Allows adding logging/KV/PE RGs later if needed

I strongly recommend leaving it as-is.
*/