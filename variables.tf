variable "location" {
  default = "West US 2"
}

variable "prefix" {
  type    = string
  default = "syn"
}

variable "environment_code" {
  description = "Environment short code: nonprod | qa | prod"
  type        = string
  default = "nonprod"
}

resource "random_string" "postfix" {
  length  = 6
  special = false
  upper   = false
}

variable "aad_login" {
  description = "AAD login"
  type = object({
    name      = string
    object_id = string
    tenant_id = string
  })
  default = {
    name      = "AzureAD Admin"
    object_id = "00000000-0000-0000-0000-000000000000"
    tenant_id = "00000000-0000-0000-0000-000000000000"
  }
}

variable "jumphost_username" {
  default = "azureuser"
}

variable "jumphost_password" {
  default = "ThisIsNotVerySecure!"
}

variable "synadmin_username" {
  default = "sqladminuser"
}

variable "synadmin_password" {
  default = "ThisIsNotVerySecure!"
}

variable "enable_syn_sqlpool" {
  description = "Variable to enable or disable Synapse Dedicated SQL pool deployment"
  default     = true
}

variable "enable_syn_sparkpool" {
  description = "Variable to enable or disable Synapse Spark pool deployment"
  default     = false
}


variable "resource_groups" {
  description = "Map of resource group names to their properties"
  type = map(object({
    location = string
    tags     = optional(map(string), {})
  }))
}

variable "synapse_public_network_access_enabled" {
  description = "Enable Synapse public network access during bootstrap."
  type        = bool
  default     = true
}

variable "allow_public_ip_firewall_rule" {
  description = "Create a firewall rule that allows the current public IP to access Synapse when public access is enabled."
  type        = bool
  default     = true
}
