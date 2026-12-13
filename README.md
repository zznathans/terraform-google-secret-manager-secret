# terraform-google-secret-manager-secret

Terraform / OpenTofu module for a GCP Secret Manager secret holding a JSON object. It takes a
`map(string)` and stores its JSON encoding as the secret's current version, either as a global
secret (automatic or user-managed replication) or as a regional secret.

## Usage

Global secret, replicated automatically:

```hcl
module "secret" {
  source = "git::https://github.com/zznathans/terraform-google-secret-manager-secret.git?ref=<version>"

  project   = "my-gcp-project"
  secret_id = "myapp-config"
  data = {
    api_url = "https://api.example.com"
    api_key = var.api_key
  }
}
```

Global secret replicated to chosen regions:

```hcl
  replication = {
    automatic = false
    locations = ["us-east1", "us-west1"]
  }
```

Regional secret:

```hcl
  location = "us-east1"
```

### From a database module

[`terraform-digitalocean-managed-database`](https://github.com/zznathans/terraform-digitalocean-managed-database)
exposes per-user connection details as `map(string)`, so they pass straight in. Iterate over the
map you give it as `users`: Terraform won't `for_each` over the sensitive `connections` output.

```hcl
locals {
  users = { app = { database = "app" } }
}

module "db" {
  source = "git::https://github.com/zznathans/terraform-digitalocean-managed-database.git?ref=<version>"
  # ...
  users               = local.users
  metrics_credentials = true
}

module "db_secret" {
  for_each = local.users
  source   = "git::https://github.com/zznathans/terraform-google-secret-manager-secret.git?ref=<version>"

  project   = "my-gcp-project"
  secret_id = "myapp-db-${each.key}"
  data      = module.db.connections[each.key]
}

module "db_metrics_secret" {
  source = "git::https://github.com/zznathans/terraform-google-secret-manager-secret.git?ref=<version>"

  project   = "my-gcp-project"
  secret_id = "myapp-db-metrics"
  data      = module.db.metrics
}
```

## Requirements

| Name | Version |
|------|---------|
| Terraform / OpenTofu | `>= 1.3.0` |
| [google](https://registry.terraform.io/providers/hashicorp/google/latest) | `>= 6.50` |

The caller configures the `google` provider and its credentials. The identity needs
`roles/secretmanager.admin` on the project, or a role with the same secret and version permissions.

## Inputs

| Name | Type | Default | Description |
|------|------|---------|-------------|
| `project` | `string` | | GCP project to create the secret in. |
| `secret_id` | `string` | | Secret ID: 1-255 letters, digits, `-` or `_`. |
| `data` | `map(string)` | | Key/value pairs, stored as a JSON object (sensitive). |
| `location` | `string` | `null` | Region for a regional secret. Null creates a global secret. |
| `replication` | `object` | `{ automatic = true }` | Global secrets only. `automatic = false` with `locations` for user-managed replication. |
| `labels` | `map(string)` | `{}` | Lowercase labels; `managed-by = "terraform"` is always added. |
| `deletion_protection` | `bool` | `false` | Refuse to destroy the secret while true. |

## Outputs

| Name | Description |
|------|-------------|
| `id` | ID of the secret. |
| `name` | Resource name of the secret. |
| `secret_id` | ID the secret was created with. |
| `location` | Region of a regional secret, or null. |
| `version` | Resource name of the current version. |

## Notes

- Changing `data` adds a new version and destroys the previous one, so only the current value
  is kept.
- The value is stored in Terraform state, as is everything passed in `data`. Keep the state
  backend private.

## Releases

Releases are cut by semantic-release on every push to `main`, from
[Conventional Commits](https://www.conventionalcommits.org/) messages (`feat:`, `fix:`,
`feat!:` for breaking changes). Tags are plain versions, e.g. `1.2.0`.

## License

MIT. See [LICENSE](LICENSE).
