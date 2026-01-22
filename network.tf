# Virtual Network

resource "azurerm_virtual_network" "syn_vnet" {
  name                = "vnet-${local.safe_basename}"
  address_space       = ["10.0.0.0/16"]
  resource_group_name = azurerm_resource_group.rg[local.synapse_rg_name].name
  location            = azurerm_resource_group.rg[local.synapse_rg_name].location
}

# Subnets

resource "azurerm_subnet" "syn_snet_default" {
  name                                           = "snet-${local.safe_basename}"
  resource_group_name                            = azurerm_resource_group.rg[local.synapse_rg_name].name
  virtual_network_name                           = azurerm_virtual_network.syn_vnet.name
  address_prefixes                               = ["10.0.1.0/24"]
  service_endpoints                              = []
 # private_endpoint_network_policies_enabled = true
}

resource "azurerm_subnet" "syn_snet_bastion" {
  name                 = "AzureBastionSubnet"
  resource_group_name = azurerm_resource_group.rg[local.synapse_rg_name].name
  virtual_network_name = azurerm_virtual_network.syn_vnet.name
  address_prefixes     = ["10.0.10.0/27"]
}