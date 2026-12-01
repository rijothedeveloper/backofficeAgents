resource "google_cloud_run_v2_service" "this" {
  project  = var.project_id
  location = var.region
  name     = var.name

  # Reachable from the internet at the network level. Who may actually call it
  # is decided by IAM below: nobody, unless var.public is true.
  ingress = "INGRESS_TRAFFIC_ALL"

  # Dev only: lets `terraform destroy` remove the service.
  deletion_protection = false

  template {
    service_account = var.service_account_email

    scaling {
      min_instance_count = 0 # scale to zero when idle
      max_instance_count = 1 # cost cap for dev
    }

    containers {
      image = var.image

      ports {
        container_port = var.port
      }

      resources {
        limits = {
          cpu    = "1"
          memory = "512Mi"
        }
      }

      # A new revision receives traffic only after this check passes.
      startup_probe {
        http_get {
          path = var.health_path
        }
        period_seconds    = 2
        timeout_seconds   = 1
        failure_threshold = 15
      }
    }
  }
}

# Created only when var.public is true.
resource "google_cloud_run_v2_service_iam_member" "public" {
  count = var.public ? 1 : 0

  project  = var.project_id
  location = var.region
  name     = google_cloud_run_v2_service.this.name
  role     = "roles/run.invoker"
  member   = "allUsers"
}
