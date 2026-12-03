variable "project_id" {
  description = "Existing Google Cloud project ID with billing enabled."
  type        = string
}

variable "region" {
  description = "Google Cloud region for the function and its source bucket."
  type        = string
  default     = "us-central1"
}

variable "function_name" {
  description = "Function name, also used as the prefix for dedicated service accounts."
  type        = string
  default     = "probot-webhook"

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{0,20}[a-z0-9]$", var.function_name))
    error_message = "Use 2-22 lowercase letters, digits, or hyphens, starting with a letter and ending with a letter or digit."
  }
}

variable "app_id" {
  description = "GitHub App ID (not the client ID)."
  type        = string
}

variable "private_key_secret_id" {
  description = "Existing Secret Manager secret in project_id containing the GitHub App PEM private key."
  type        = string
  default     = "probot-private-key"
}

variable "webhook_secret_id" {
  description = "Existing Secret Manager secret in project_id matching the GitHub App webhook secret."
  type        = string
  default     = "probot-webhook-secret"
}

variable "private_key_secret_version" {
  description = "Private key secret version. Change this to deploy a rotated key."
  type        = string
  default     = "1"
}

variable "webhook_secret_version" {
  description = "Webhook secret version. Change this to deploy a rotated webhook secret."
  type        = string
  default     = "1"
}
