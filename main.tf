locals {
  regional    = var.location != null
  labels      = merge(var.labels, { managed-by = "terraform" })
  secret_data = jsonencode(var.data)
}

# Global secret

resource "google_secret_manager_secret" "this" {
  count = local.regional ? 0 : 1

  project             = var.project
  secret_id           = var.secret_id
  labels              = local.labels
  deletion_protection = var.deletion_protection

  replication {
    dynamic "auto" {
      for_each = var.replication.automatic ? [1] : []
      content {}
    }

    dynamic "user_managed" {
      for_each = var.replication.automatic ? [] : [1]
      content {
        dynamic "replicas" {
          for_each = var.replication.locations
          content {
            location = replicas.value
          }
        }
      }
    }
  }
}

resource "google_secret_manager_secret_version" "this" {
  count = local.regional ? 0 : 1

  secret      = google_secret_manager_secret.this[0].id
  secret_data = local.secret_data
}

# Regional secret

resource "google_secret_manager_regional_secret" "this" {
  count = local.regional ? 1 : 0

  project             = var.project
  location            = var.location
  secret_id           = var.secret_id
  labels              = local.labels
  deletion_protection = var.deletion_protection

  lifecycle {
    precondition {
      condition     = var.replication.automatic && length(var.replication.locations) == 0
      error_message = "replication only applies to global secrets; leave it unset when location is set."
    }
  }
}

resource "google_secret_manager_regional_secret_version" "this" {
  count = local.regional ? 1 : 0

  secret      = google_secret_manager_regional_secret.this[0].id
  secret_data = local.secret_data
}
