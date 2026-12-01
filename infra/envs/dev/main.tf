# Dev environment: the two services and the identities they run as.

# Read the outputs of infra/bootstrap, so the project ID, region and image
# path are written down in exactly one place.
data "terraform_remote_state" "bootstrap" {
  backend = "gcs"

  config = {
    bucket = "logicshades-backoffice-dev-tfstate"
    prefix = "bootstrap"
  }
}

locals {
  project_id       = data.terraform_remote_state.bootstrap.outputs.project_id
  region           = data.terraform_remote_state.bootstrap.outputs.region
  image_repository = data.terraform_remote_state.bootstrap.outputs.image_repository
}

# One identity per service. Neither has any permissions yet: each later
# lesson grants only what that service needs.
resource "google_service_account" "orchestrator" {
  account_id   = "orchestrator"
  display_name = "Orchestrator (Cloud Run)"
}

resource "google_service_account" "gateway" {
  account_id   = "gateway"
  display_name = "Gateway (Cloud Run)"
}

module "orchestrator" {
  source = "../../modules/cloud_run_service"

  project_id            = local.project_id
  region                = local.region
  name                  = "orchestrator"
  image                 = "${local.image_repository}/orchestrator:${var.image_tag}"
  service_account_email = google_service_account.orchestrator.email
  port                  = 8000

  # Serves the dashboard API, so it is reachable without a Google identity.
  public = true
}

module "gateway" {
  source = "../../modules/cloud_run_service"

  project_id            = local.project_id
  region                = local.region
  name                  = "gateway"
  image                 = "${local.image_repository}/gateway:${var.image_tag}"
  service_account_email = google_service_account.gateway.email
  port                  = 8080

  # Private: holds every credential. Callers need the Cloud Run Invoker role.
  public = false
}
