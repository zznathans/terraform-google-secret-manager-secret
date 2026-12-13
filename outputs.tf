output "id" {
  value       = local.regional ? google_secret_manager_regional_secret.this[0].id : google_secret_manager_secret.this[0].id
  description = "ID of the secret."
}

output "name" {
  value       = local.regional ? google_secret_manager_regional_secret.this[0].name : google_secret_manager_secret.this[0].name
  description = "Resource name of the secret, e.g. projects/<number>/secrets/<secret_id> (with locations/<region> for a regional secret)."
}

output "secret_id" {
  value       = var.secret_id
  description = "ID the secret was created with."
}

output "location" {
  value       = var.location
  description = "Region of a regional secret, or null for a global secret."
}

output "version" {
  value       = local.regional ? google_secret_manager_regional_secret_version.this[0].name : google_secret_manager_secret_version.this[0].name
  description = "Resource name of the secret's current version."
}
