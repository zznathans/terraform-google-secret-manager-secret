# Runs against a mocked provider: no GCP credentials or API calls.
mock_provider "google" {}

variables {
  project   = "my-project"
  secret_id = "myapp-db-app"
  data = {
    user     = "app"
    password = "s3cret"
  }
}

run "global_automatic" {
  command = apply

  assert {
    condition     = length(google_secret_manager_secret.this) == 1 && length(google_secret_manager_regional_secret.this) == 0
    error_message = "Creates a global secret when location is unset."
  }

  assert {
    condition     = length(google_secret_manager_secret.this[0].replication[0].auto) == 1 && length(google_secret_manager_secret.this[0].replication[0].user_managed) == 0
    error_message = "Uses automatic replication by default."
  }

  assert {
    condition     = google_secret_manager_secret_version.this[0].secret_data == jsonencode({ user = "app", password = "s3cret" })
    error_message = "Stores data as JSON."
  }

  assert {
    condition     = google_secret_manager_secret.this[0].labels == tomap({ managed-by = "terraform" })
    error_message = "Always labels the secret managed-by = terraform."
  }

  assert {
    condition     = output.secret_id == "myapp-db-app" && output.location == null
    error_message = "Outputs the secret ID and a null location."
  }
}

run "global_user_managed" {
  command = plan

  variables {
    replication = { automatic = false, locations = ["us-east1", "us-west1"] }
    labels      = { app = "myapp" }
  }

  assert {
    condition     = length(google_secret_manager_secret.this[0].replication[0].auto) == 0
    error_message = "Doesn't use automatic replication."
  }

  assert {
    condition     = [for r in google_secret_manager_secret.this[0].replication[0].user_managed[0].replicas : r.location] == ["us-east1", "us-west1"]
    error_message = "Replicates to exactly the given regions."
  }

  assert {
    condition     = google_secret_manager_secret.this[0].labels == tomap({ app = "myapp", managed-by = "terraform" })
    error_message = "Merges the given labels with managed-by."
  }
}

run "regional" {
  command = apply

  variables {
    location            = "us-east1"
    deletion_protection = true
  }

  assert {
    condition     = length(google_secret_manager_regional_secret.this) == 1 && length(google_secret_manager_secret.this) == 0
    error_message = "Creates a regional secret when location is set."
  }

  assert {
    condition     = google_secret_manager_regional_secret.this[0].location == "us-east1" && google_secret_manager_regional_secret.this[0].deletion_protection
    error_message = "Creates it in the given region, with deletion protection passed through."
  }

  assert {
    condition     = google_secret_manager_regional_secret_version.this[0].secret_data == jsonencode({ user = "app", password = "s3cret" })
    error_message = "Stores data as JSON."
  }

  assert {
    condition     = output.location == "us-east1"
    error_message = "Outputs the region."
  }
}

run "replication_with_location" {
  command = plan

  variables {
    location    = "us-east1"
    replication = { automatic = false, locations = ["us-west1"] }
  }

  expect_failures = [google_secret_manager_regional_secret.this]
}

run "user_managed_without_locations" {
  command = plan

  variables {
    replication = { automatic = false }
  }

  expect_failures = [var.replication]
}

run "bad_secret_id" {
  command = plan

  variables {
    secret_id = "myapp/db"
  }

  expect_failures = [var.secret_id]
}

run "uppercase_label" {
  command = plan

  variables {
    labels = { App = "myapp" }
  }

  expect_failures = [var.labels]
}
