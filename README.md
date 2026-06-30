# terraform-openab-awsecs

Terraform module to deploy [OpenAB](https://github.com/openabdev/openab) on **AWS ECS Fargate Spot** — based on the [reference architecture](https://github.com/openabdev/openab/blob/main/docs/refarch/aws-ecs-fargate-spot.md).

## Architecture

```
+-- AWS -------------------------------------------------------+
|                                                              |
|  +-- ECS Fargate Spot Task --------------------------------+ |
|  |  s3-restore (init) → openab (main) → s3-sync (sidecar) | |
|  +---------------------------------------------------------+ |
|                                                              |
|      S3 Bucket          Secrets Manager     CloudWatch Logs  |
|      (auth state)       (bot token)         (/ecs/openab)   |
+--------------------------------------------------------------+
```

## Cost

~**$3.1/month** (Fargate Spot 0.25 vCPU + 512MB + S3 + Secrets Manager)

## Prerequisites

- Terraform >= 1.5
- AWS credentials configured (`aws configure` or `aws sso login`)
- Discord bot token from [Discord Developer Portal](https://discord.com/developers/applications)
- Config gist URL (see [reference architecture](https://github.com/openabdev/openab/blob/main/docs/refarch/aws-ecs-fargate-spot.md#5-config-gist))

## Usage

```bash
# 1. Clone
git clone https://github.com/chisatobot1102-collab/terraform-openab-awsecs.git
cd terraform-openab-awsecs

# 2. Configure
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your values

# 3. Deploy
terraform init
terraform plan
terraform apply

# 4. Authenticate (one-time, after task is running)
# Use the exec_command from terraform output:
terraform output -raw exec_command | bash
```

## Inputs

| Variable | Description | Default |
|----------|-------------|---------|
| `aws_region` | AWS region | `us-east-1` |
| `project_name` | Project name for resource naming | `openab` |
| `bot_name` | Bot instance name | `mybot` |
| `discord_bot_token` | Discord bot token (sensitive) | — |
| `config_gist_url` | Raw URL of config.toml gist | — |
| `openab_image` | Container image | `ghcr.io/openabdev/openab:latest` |
| `task_cpu` | CPU units (256 = 0.25 vCPU) | `256` |
| `task_memory` | Memory in MB | `512` |
| `desired_count` | Number of tasks | `1` |
| `enable_exec` | Enable ECS Exec | `true` |
| `vpc_cidr` | VPC CIDR block | `10.0.0.0/16` |
| `backend_agent` | OpenAB backend agent | `openab` |

## Outputs

| Output | Description |
|--------|-------------|
| `ecs_cluster_name` | ECS cluster name |
| `ecs_service_name` | ECS service name |
| `s3_state_bucket` | S3 bucket for auth persistence |
| `secret_arn` | Secrets Manager ARN |
| `exec_command` | Command to exec into task for auth |

## Day-2 Operations

```bash
# Scale up
terraform apply -var="task_cpu=512" -var="task_memory=1024"

# Force new deployment
aws ecs update-service --cluster openab --service openab-mybot --force-new-deployment

# Tail logs
aws logs tail /ecs/openab --follow

# Exec into container
aws ecs execute-command --cluster openab --task <TASK_ID> \
  --container openab --interactive --command "/bin/sh"
```

## Notes

- **Spot interruption**: Tasks may be reclaimed with 2-min notice. Auth persists via S3 and auto-recovers.
- **No NAT needed**: Public subnet + public IP provides direct internet access.
- **Memory**: 512MB is tight (~370MB idle). Use `task_memory=1024` if OOM occurs.
- **Auth is manual**: `kiro-cli login --use-device-flow` requires browser interaction (one-time).

## License

MIT
