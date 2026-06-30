variable "aws_region" {
  description = "AWS region to deploy resources"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Project name used for resource naming"
  type        = string
  default     = "openab"
}

variable "bot_name" {
  description = "Name of the bot instance (used in ECS service name)"
  type        = string
  default     = "mybot"
}

variable "discord_bot_token" {
  description = "Discord bot token (stored in Secrets Manager)"
  type        = string
  sensitive   = true
}

variable "config_gist_url" {
  description = "Raw URL of the config.toml GitHub Gist"
  type        = string
}

variable "openab_image" {
  description = "Container image for OpenAB"
  type        = string
  default     = "ghcr.io/openabdev/openab:latest"
}

variable "task_cpu" {
  description = "Task CPU units (256 = 0.25 vCPU)"
  type        = number
  default     = 256
}

variable "task_memory" {
  description = "Task memory in MB"
  type        = number
  default     = 512
}

variable "desired_count" {
  description = "Number of ECS tasks to run"
  type        = number
  default     = 1
}

variable "enable_exec" {
  description = "Enable ECS Exec for interactive shell access"
  type        = bool
  default     = true
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnet_cidrs" {
  description = "CIDR blocks for public subnets"
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24"]
}

variable "availability_zones" {
  description = "Availability zones for subnets"
  type        = list(string)
  default     = ["us-east-1a", "us-east-1b"]
}

variable "backend_agent" {
  description = "OpenAB backend agent name"
  type        = string
  default     = "openab"
}
