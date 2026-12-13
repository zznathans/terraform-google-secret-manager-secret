variable "project" {
  type        = string
  description = "ID of the GCP project to create the secret in."
}

variable "secret_id" {
  type        = string
  description = "ID of the secret: letters, digits, hyphens and underscores, at most 255 characters."

  validation {
    condition     = can(regex("^[A-Za-z0-9_-]{1,255}$", var.secret_id))
    error_message = "secret_id must be 1-255 letters, digits, hyphens or underscores."
  }
}

variable "data" {
  type        = map(string)
  sensitive   = true
  description = "Key/value pairs to store. The secret's value is their JSON encoding, e.g. {\"user\":\"app\",\"password\":\"...\"}."
}

variable "location" {
  type        = string
  default     = null
  description = "Region for a regional secret, e.g. \"us-east1\". Null creates a global secret, replicated as replication says."
}

variable "replication" {
  type = object({
    automatic = optional(bool, true)
    locations = optional(list(string), [])
  })
  default     = {}
  description = <<-EOT
    Replication for a global secret (location = null).
    automatic = true (the default): Google chooses where to replicate.
    automatic = false: replicate to exactly the regions in locations.
  EOT

  validation {
    condition     = var.replication.automatic ? length(var.replication.locations) == 0 : length(var.replication.locations) > 0
    error_message = "replication.locations is required when automatic = false, and must be empty when automatic = true."
  }

  validation {
    condition     = length(distinct(var.replication.locations)) == length(var.replication.locations)
    error_message = "replication.locations must not list the same region twice."
  }
}

variable "labels" {
  type        = map(string)
  default     = {}
  description = "Labels for the secret. GCP requires lowercase keys and values. managed-by = \"terraform\" is always added."

  validation {
    condition = alltrue([
      for k, v in var.labels :
      can(regex("^[a-z][a-z0-9_-]{0,62}$", k)) && can(regex("^[a-z0-9_-]{0,63}$", v))
    ])
    error_message = "labels keys must start with a lowercase letter, and keys and values may only contain lowercase letters, digits, hyphens and underscores (at most 63 characters)."
  }
}

variable "deletion_protection" {
  type        = bool
  default     = false
  description = "Refuse to destroy the secret while true."
}
