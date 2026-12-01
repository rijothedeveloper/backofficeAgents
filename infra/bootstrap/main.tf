# Bootstrap: the things that must exist before anything else can be deployed.
# Applied rarely. Everything that changes often lives in infra/envs/.

resource "google_project" "dev" {
  project_id      = var.project_id
  name            = "Logic Shades Backoffice Dev"
  org_id          = var.org_id
  billing_account = var.billing_account

  # A new project comes with a wide-open "default" network. We do not use it.
  auto_create_network = false

  # Terraform refuses to delete the project unless this is changed first.
  deletion_policy = "PREVENT"
}

# Google Cloud APIs are off until enabled, one by one, per project.
resource "google_project_service" "enabled" {
  for_each = toset([
    "artifactregistry.googleapis.com",
    "cloudresourcemanager.googleapis.com",
    "iam.googleapis.com",
    "run.googleapis.com",
    "storage.googleapis.com",
  ])

  project = google_project.dev.project_id
  service = each.value

  # Destroying this resource leaves the API on, so nothing else breaks.
  disable_on_destroy = false
}

# Holds Terraform state for this root and for infra/envs/dev.
resource "google_storage_bucket" "tfstate" {
  project  = google_project.dev.project_id
  name     = "${var.project_id}-tfstate"
  location = var.region

  # Keep old versions of the state file, so a bad write can be undone.
  versioning {
    enabled = true
  }

  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"

  lifecycle {
    prevent_destroy = true
  }

  depends_on = [google_project_service.enabled]
}

# One Docker repository for both service images.
resource "google_artifact_registry_repository" "services" {
  project       = google_project.dev.project_id
  location      = var.region
  repository_id = "services"
  format        = "DOCKER"
  description   = "Container images for the orchestrator and the gateway"

  depends_on = [google_project_service.enabled]
}
