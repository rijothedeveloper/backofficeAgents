terraform {
  required_version = "~> 1.16"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 8.12"
    }
  }

  backend "gcs" {
    bucket = "logicshades-backoffice-dev-tfstate"
    prefix = "envs/dev"
  }
}

provider "google" {
  project = local.project_id
  region  = local.region
}
