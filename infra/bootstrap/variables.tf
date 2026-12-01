variable "project_id" {
  description = "ID of the dev project. Globally unique and permanent."
  type        = string
}

variable "org_id" {
  description = "Numeric ID of the organization that owns the project."
  type        = string
}

variable "billing_account" {
  description = "Billing account ID to attach to the project."
  type        = string
}

variable "region" {
  description = "Region for every regional resource."
  type        = string
  default     = "us-central1"
}
