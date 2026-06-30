output "ecs_cluster_name" {
  description = "ECS cluster name"
  value       = aws_ecs_cluster.main.name
}

output "ecs_service_name" {
  description = "ECS service name"
  value       = aws_ecs_service.openab.name
}

output "s3_state_bucket" {
  description = "S3 bucket for auth state persistence"
  value       = aws_s3_bucket.state.bucket
}

output "secret_arn" {
  description = "Secrets Manager secret ARN"
  value       = aws_secretsmanager_secret.openab.arn
}

output "log_group" {
  description = "CloudWatch log group name"
  value       = aws_cloudwatch_log_group.openab.name
}

output "vpc_id" {
  description = "VPC ID"
  value       = aws_vpc.main.id
}

output "security_group_id" {
  description = "Security group ID for ECS tasks"
  value       = aws_security_group.ecs_tasks.id
}

output "exec_command" {
  description = "Command to exec into the running task for auth"
  value       = <<-EOT
    TASK_ID=$(aws ecs list-tasks --cluster ${aws_ecs_cluster.main.name} --service-name ${aws_ecs_service.openab.name} \
      --desired-status RUNNING --query 'taskArns[0]' --output text --region ${var.aws_region} | awk -F/ '{print $NF}')
    aws ecs execute-command --cluster ${aws_ecs_cluster.main.name} --task $TASK_ID \
      --container openab --interactive --region ${var.aws_region} \
      --command "kiro-cli login --use-device-flow"
  EOT
}
