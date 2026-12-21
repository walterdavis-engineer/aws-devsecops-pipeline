output "ecr_repository_url" {
  description = "Push images here."
  value       = aws_ecr_repository.app.repository_url
}

output "github_actions_role_arn" {
  description = "Set this as the AWS_DEPLOY_ROLE_ARN GitHub Actions secret."
  value       = aws_iam_role.github_actions.arn
}

output "app_runner_service_arn" {
  description = "Set this as the APP_RUNNER_SERVICE_ARN GitHub Actions secret (after create_app_runner = true)."
  value       = try(aws_apprunner_service.app[0].arn, "not-created-yet (set create_app_runner = true)")
}

output "app_url" {
  description = "Public HTTPS URL of the deployed service."
  value       = try("https://${aws_apprunner_service.app[0].service_url}", "not-created-yet (set create_app_runner = true)")
}
