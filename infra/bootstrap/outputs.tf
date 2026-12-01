output "project_id" {
  value = google_project.dev.project_id
}

output "region" {
  value = var.region
}

output "tfstate_bucket" {
  value = google_storage_bucket.tfstate.name
}

output "image_repository" {
  description = "Prefix for image names: <this>/<service>:<tag>"
  value       = "${var.region}-docker.pkg.dev/${google_project.dev.project_id}/${google_artifact_registry_repository.services.repository_id}"
}
