# Azure Synapse Private Link Hub 

resource "azurerm_synapse_private_link_hub" "syn_hub" {
  name                = "synplh${local.safe_basename}"
  location            = azurerm_resource_group.rg[local.synapse_rg_name].location
  resource_group_name = azurerm_resource_group.rg[local.synapse_rg_name].name

}

# DNS Zones

resource "azurerm_private_dns_zone" "syn_hub_zone_web" {
  name                = "privatelink.azuresynapse.net"
  resource_group_name = azurerm_resource_group.rg[local.synapse_rg_name].name
}

# Private Endpoint configuration

resource "azurerm_private_endpoint" "syn_hub_pe_web" {
  name                = "pe-${azurerm_synapse_private_link_hub.syn_hub.name}-web"
  location            = azurerm_resource_group.rg[local.synapse_rg_name].location
  resource_group_name = azurerm_resource_group.rg[local.synapse_rg_name].name
  subnet_id           = azurerm_subnet.syn_snet_default.id

  private_service_connection {
    name                           = "psc-web-${local.safe_basename}"
    private_connection_resource_id = azurerm_synapse_private_link_hub.syn_hub.id
    subresource_names              = ["web"]
    is_manual_connection           = false
  }

  private_dns_zone_group {
    name                 = "private-dns-zone-group-syn-web"
    private_dns_zone_ids = [azurerm_private_dns_zone.syn_hub_zone_web.id]
  }
}