variable "project_id" {
  description = "Project the service runs in."
  type        = string
}

variable "region" {
  description = "Region the service runs in."
  type        = string
}

variable "name" {
  description = "Service name, for example gateway."
  type        = string
}

variable "image" {
  description = "Full image reference, including tag or digest."
  type        = string
}

variable "service_account_email" {
  description = "Identity the service runs as."
  type        = string
}

variable "port" {
  description = "Port the container listens on."
  type        = number
}

variable "public" {
  description = "If true, anyone on the internet may call the service. If false, callers need the Cloud Run Invoker role."
  type        = bool
  default     = false
}

variable "health_path" {
  description = "HTTP path that returns 200 when the service is ready."
  type        = string
  default     = "/health"
}
