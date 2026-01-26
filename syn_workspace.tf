# Azure Synapse Workspace 

variable "synapse_workspace_name_prefix" {
  description = "Prefix for the Azure Synapse workspace name."
  type        = string
  default     = "syn-analytics-sgss"
}

resource "azurerm_synapse_workspace" "syn_ws" {
  name                                 = "${var.synapse_workspace_name_prefix}-${local.safe_basename}"
  resource_group_name = azurerm_resource_group.rg[local.synapse_rg_name].name
  location            = azurerm_resource_group.rg[local.synapse_rg_name].location
  storage_data_lake_gen2_filesystem_id = azurerm_storage_data_lake_gen2_filesystem.syn_ws_adls.id

  sql_administrator_login          = var.synadmin_username
  sql_administrator_login_password = var.synadmin_password

  managed_virtual_network_enabled = true
  managed_resource_group_name = "${azurerm_resource_group.rg[local.synapse_rg_name].name}-syn-managed"

  aad_admin {
    login     = var.aad_login.name
    object_id = var.aad_login.object_id
    tenant_id = var.aad_login.tenant_id
  }

  identity {
    type = "SystemAssigned"
  }
}

# Virtual Network & Firewall configuration



resource "azurerm_synapse_firewall_rule" "syn_ws_firewall_allow_my_ip" {
  name                 = "AllowMyPublicIp"
  synapse_workspace_id = azurerm_synapse_workspace.syn_ws.id
  start_ip_address     = chomp(data.http.ip.response_body)
  end_ip_address       = chomp(data.http.ip.response_body)
}


# DNS Zones

resource "azurerm_private_dns_zone" "syn_ws_zone_dev" {
  name                = "privatelink.dev.azuresynapse.net"
  resource_group_name = azurerm_resource_group.rg[local.synapse_rg_name].name
}

resource "azurerm_private_dns_zone" "syn_ws_zone_sql" {
  name                = "privatelink.sql.azuresynapse.net"
  resource_group_name = azurerm_resource_group.rg[local.synapse_rg_name].name
}

# Linking of DNS zones to Virtual Network

resource "azurerm_private_dns_zone_virtual_network_link" "syn_ws_zone_dev_link" {
  name                  = "${random_string.postfix.result}_link_dev"
  resource_group_name = azurerm_resource_group.rg[local.synapse_rg_name].name
  private_dns_zone_name = azurerm_private_dns_zone.syn_ws_zone_dev.name
  virtual_network_id    = azurerm_virtual_network.syn_vnet.id
}

resource "azurerm_private_dns_zone_virtual_network_link" "syn_ws_zone_sql_link" {
  name                  = "${random_string.postfix.result}-link-sql"
  resource_group_name = azurerm_resource_group.rg[local.synapse_rg_name].name
  private_dns_zone_name = azurerm_private_dns_zone.syn_ws_zone_sql.name
  virtual_network_id    = azurerm_virtual_network.syn_vnet.id
  depends_on = [
    azurerm_private_dns_zone.syn_ws_zone_sql,
    azurerm_virtual_network.syn_vnet
  ]
}

# Private Endpoint configuration

resource "azurerm_private_endpoint" "syn_ws_pe_dev" {
  name                = "pe-${azurerm_synapse_workspace.syn_ws.name}-dev"
  location            = azurerm_resource_group.rg[local.synapse_rg_name].location
  resource_group_name = azurerm_resource_group.rg[local.synapse_rg_name].name
  subnet_id           = azurerm_subnet.syn_snet_default.id

  private_service_connection {
    name                           = "psc-dev-${local.safe_basename}"
    private_connection_resource_id = azurerm_synapse_workspace.syn_ws.id
    subresource_names              = ["dev"]
    is_manual_connection           = false
  }

  private_dns_zone_group {
    name                 = "private-dns-zone-group-dev"
    private_dns_zone_ids = [azurerm_private_dns_zone.syn_ws_zone_dev.id]
  }
}

resource "azurerm_private_endpoint" "syn_ws_pe_sql" {
  name                = "pe-${azurerm_synapse_workspace.syn_ws.name}-sql"
  location            = azurerm_resource_group.rg[local.synapse_rg_name].location
  resource_group_name = azurerm_resource_group.rg[local.synapse_rg_name].name
  subnet_id           = azurerm_subnet.syn_snet_default.id

  private_service_connection {
    name                           = "psc-sql-${local.safe_basename}"
    private_connection_resource_id = azurerm_synapse_workspace.syn_ws.id
    subresource_names              = ["sql"]
    is_manual_connection           = false
  }

  private_dns_zone_group {
    name                 = "private-dns-zone-group-sql"
    private_dns_zone_ids = [azurerm_private_dns_zone.syn_ws_zone_sql.id]
  }
}

resource "azurerm_private_endpoint" "syn_ws_pe_sqlondemand" {
  name                = "pe-${azurerm_synapse_workspace.syn_ws.name}-sqlondemand"
  location            = azurerm_resource_group.rg[local.synapse_rg_name].location
  resource_group_name = azurerm_resource_group.rg[local.synapse_rg_name].name
  subnet_id           = azurerm_subnet.syn_snet_default.id

  private_service_connection {
    name                           = "psc-sqlondemand-${local.safe_basename}"
    private_connection_resource_id = azurerm_synapse_workspace.syn_ws.id
    subresource_names              = ["sqlondemand"]
    is_manual_connection           = false
  }

  private_dns_zone_group {
    name                 = "private-dns-zone-group-sqlondemand"
    private_dns_zone_ids = [azurerm_private_dns_zone.syn_ws_zone_sql.id]
  }
}

# Managed Private Endpoint configuration

resource "azurerm_synapse_managed_private_endpoint" "syn_ws_pe_managed_sa_dfs" {
  name                 = "pe-dfs-managed-${local.safe_basename}"
  synapse_workspace_id = azurerm_synapse_workspace.syn_ws.id
  target_resource_id   = azurerm_storage_account.syn_st.id
  subresource_name     = "dfs"

  depends_on = [
    azurerm_synapse_firewall_rule.syn_ws_firewall_allow_my_ip,
    azurerm_private_endpoint.syn_ws_pe_sqlondemand,
    azurerm_private_endpoint.syn_ws_pe_sql,
    azurerm_private_endpoint.syn_ws_pe_dev
  ]
}

resource "azurerm_synapse_managed_private_endpoint" "syn_ws_pe_managed_kv" {
  name                 = "pe-kv-managed-${local.safe_basename}"
  synapse_workspace_id = azurerm_synapse_workspace.syn_ws.id
  target_resource_id   = azurerm_key_vault.syn_kv.id
  subresource_name     = "vault"

  depends_on = [azurerm_synapse_firewall_rule.syn_ws_firewall_allow_my_ip]
}


# Once the Synapse Managed Endpoint request has been created, approve it 

resource "null_resource" "azurecli_syn_approve_pe_adf_01" {

  provisioner "local-exec" {

    interpreter = ["PowerShell", "-Command"]
    working_dir = path.module


    command = <<EOT
          $synId=(az storage account show -n $env:storageAccountName --query "privateEndpointConnections[2].id" -o tsv).Trim()
          Write-Host "APPROVING |$synId|"
          if (-not [string]::IsNullOrWhiteSpace($synId)) {
          az storage account private-endpoint-connection approve -g $env:resourceGroup --id $synId --description "Approved by Terraform"
          }
      EOT

    environment = {
      storageAccountName = azurerm_storage_account.syn_st.name
      resourceGroup      = azurerm_resource_group.rg[local.synapse_rg_name].name
    }
  }

  depends_on = [
    time_sleep.wait_50_seconds
  ]
}

resource "null_resource" "azurecli_syn_approve_pe_kv_01" {
 triggers = {
    # Ensure this runs if the Key Vault is recreated
    kv_id = azurerm_key_vault.syn_kv.id
  }
  provisioner "local-exec" {

    interpreter = ["PowerShell", "-Command"]
    working_dir = path.module


    command = <<EOT
          $synId=(az keyvault show -n $env:KV_NAME --query "properties.privateEndpointConnections[1].id" -o tsv).Trim()
          Write-Host "APPROVING |$synId|"
          if (-not [string]::IsNullOrWhiteSpace($synId)) {
          az keyvault private-endpoint-connection approve --id $synId --description "Approved by Terraform"
          } else {
              Write-Error "Could not find Private Endpoint Connection ID"
              exit 1
          }
      EOT

    environment = {
      KV_NAME = azurerm_key_vault.syn_kv.name
      RG_NAME = azurerm_resource_group.rg[local.synapse_rg_name].name
    }
  }

  depends_on = [
    time_sleep.wait_50_seconds
  ]
}

resource "null_resource" "azurecli_syn_add_exception_01" {
  triggers = {
    workspace_id = azurerm_synapse_workspace.syn_ws.id
    storage_id   = azurerm_storage_account.syn_st.id
  }
  provisioner "local-exec" {

    # https://docs.microsoft.com/en-us/azure/synapse-analytics/sql/develop-storage-files-storage-access-control?tabs=user-identity
    command = "az storage account network-rule add --resource-group $env:resourceGroup --account-name $env:storageAccountName --tenant-id $env:tenantId --resource-id $env:synWorkspaceId"
    interpreter = ["PowerShell", "-Command"] 
    environment = {
      storageAccountName = azurerm_storage_account.syn_st.name
      resourceGroup      = azurerm_resource_group.rg[local.synapse_rg_name].name
      tenantId           = var.aad_login.tenant_id
      synWorkspaceId     = azurerm_synapse_workspace.syn_ws.id
    }
  }

  depends_on = [
    time_sleep.wait_50_seconds
  ]
}

resource "time_sleep" "wait_50_seconds" {

  depends_on = [
    azurerm_synapse_managed_private_endpoint.syn_ws_pe_managed_sa_dfs,
    azurerm_synapse_managed_private_endpoint.syn_ws_pe_managed_kv
  ]

  create_duration = "50s"
}