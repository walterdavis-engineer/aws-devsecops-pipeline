variable "aws_region" {
  description = "AWS region to deploy into."
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Name prefix used for all resources (ECR repo, App Runner service, roles)."
  type        = string
  default     = "copious-devsecops-demo"
}

variable "github_repo" {
  description = "GitHub repo allowed to assume the deploy role, as 'owner/repo'."
  type        = string
  # Example: "walterdavis/aws-devsecops-pipeline"
}

variable "github_branch" {
  description = "Branch allowed to deploy via OIDC."
  type        = string
  default     = "main"
}

variable "container_port" {
  description = "Port the container listens on."
  type        = number
  default     = 8080
}

variable "create_app_runner" {
  description = <<-EOT
    Whether to create the App Runner service. Leave false for the FIRST apply
    (ECR must exist and hold an image before App Runner can start). After you
    push an initial image, set this to true and apply again.
  EOT
  type        = bool
  default     = false
}

variable "enable_security_services" {
  description = <<-EOT
    Enable account-level security monitoring (GuardDuty, Security Hub, CloudTrail).
    These are low-cost but NOT free. Set to false to keep spend at zero while you
    build, then true when you want the Security Hub screenshots.
  EOT
  type        = bool
  default     = true
}
