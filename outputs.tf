output "project_id" {
  description = "GCP project id."
  value       = var.project_id
}

output "vpc_name" {
  description = "Created VPC name."
  value       = module.vpc.name
}

output "vpc_self_link" {
  description = "Created VPC self link."
  value       = module.vpc.self_link
}
