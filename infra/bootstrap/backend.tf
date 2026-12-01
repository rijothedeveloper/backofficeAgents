# State for this root lives in the bucket this root creates.
# First apply ran with local state; it was then moved here with
# `terraform init -migrate-state`. See docs/adr/ADR-13-terraform-roots-and-state.md for the reasoning.
terraform {
  backend "gcs" {
    bucket = "logicshades-backoffice-dev-tfstate"
    prefix = "bootstrap"
  }
}
