# Resource name prefix
prefix="syn-nonprod"

# Deployment location
location="West US 2"

# Jumpbox login credentials
jumphost_username="azureuser"
jumphost_password="ThisIsNotVerySecure!"

# Synapse SQL admin credentials
synadmin_username = "sqladminuser"
synadmin_password = "ThisIsNotVerySecure!"

# Synapse AAD login credentials
aad_login = {
  name = "synapse-admins"
  object_id = "33940b99-b43d-4399-bb64-d7237ebd3082"
  tenant_id = "e8c6dc06-ae2b-42e9-9aed-b34d607cd547"
}
environment_code = "nonprod"
resource_groups = {
  "rg-GA-SynapseNonProdsgss-01-az"        = { location = "West US 2", tags = { Environment = "NonProd" } }
  }