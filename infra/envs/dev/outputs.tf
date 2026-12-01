output "orchestrator_url" {
  value = module.orchestrator.url
}

output "gateway_url" {
  value = module.gateway.url
}

output "gateway_service_account_email" {
  value = google_service_account.gateway.email
}

