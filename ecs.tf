# ECS Cluster with Fargate Spot capacity provider
resource "aws_ecs_cluster" "main" {
  name = var.project_name

  setting {
    name  = "containerInsights"
    value = "disabled"
  }
}

resource "aws_ecs_cluster_capacity_providers" "main" {
  cluster_name = aws_ecs_cluster.main.name

  capacity_providers = ["FARGATE_SPOT", "FARGATE"]

  default_capacity_provider_strategy {
    capacity_provider = "FARGATE_SPOT"
    weight            = 1
    base              = 1
  }
}

# Task Definition with 3 containers:
# 1. s3-restore (init) - pull auth state from S3
# 2. openab (main/essential) - the bot process
# 3. s3-sync (sidecar) - push auth to S3 every 5 min
resource "aws_ecs_task_definition" "openab" {
  family                   = "${var.project_name}-${var.bot_name}"
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]
  cpu                      = tostring(var.task_cpu)
  memory                   = tostring(var.task_memory)
  execution_role_arn       = aws_iam_role.ecs_execution.arn
  task_role_arn            = aws_iam_role.ecs_task.arn

  runtime_platform {
    operating_system_family = "LINUX"
    cpu_architecture        = "ARM64"
  }

  volume {
    name = "agent-data"
  }

  container_definitions = jsonencode([
    # Init container: restore auth state from S3
    {
      name      = "s3-restore"
      image     = "amazon/aws-cli"
      essential = false
      command = [
        "sh", "-c",
        "aws s3 sync s3://${aws_s3_bucket.state.bucket}/${var.bot_name}/ /data/ && chown -R 1000:1000 /data/ || true"
      ]
      mountPoints = [
        {
          sourceVolume  = "agent-data"
          containerPath = "/data"
          readOnly      = false
        }
      ]
      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.openab.name
          "awslogs-region"        = var.aws_region
          "awslogs-stream-prefix" = "s3-restore"
        }
      }
    },
    # Main container: OpenAB bot
    {
      name      = "openab"
      image     = var.openab_image
      essential = true
      command = [
        "sh", "-c",
        "cp -a /data/. $HOME/ 2>/dev/null || true && exec openab run -c ${var.config_gist_url}"
      ]
      environment = [
        { name = "OPENAB_AGENT_NAME", value = var.bot_name },
        { name = "OPENAB_BACKEND_AGENT", value = var.backend_agent },
        { name = "STATE_BUCKET", value = aws_s3_bucket.state.bucket }
      ]
      secrets = [
        {
          name      = "DISCORD_BOT_TOKEN"
          valueFrom = "${aws_secretsmanager_secret.openab.arn}:DISCORD_BOT_TOKEN::"
        }
      ]
      mountPoints = [
        {
          sourceVolume  = "agent-data"
          containerPath = "/data"
          readOnly      = false
        }
      ]
      dependsOn = [
        {
          containerName = "s3-restore"
          condition     = "SUCCESS"
        }
      ]
      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.openab.name
          "awslogs-region"        = var.aws_region
          "awslogs-stream-prefix" = "openab"
        }
      }
    },
    # Sidecar container: sync auth state to S3 every 5 minutes
    {
      name      = "s3-sync"
      image     = "amazon/aws-cli"
      essential = false
      command = [
        "sh", "-c",
        "while true; do sleep 300; aws s3 sync /data/ s3://${aws_s3_bucket.state.bucket}/${var.bot_name}/ ; done"
      ]
      mountPoints = [
        {
          sourceVolume  = "agent-data"
          containerPath = "/data"
          readOnly      = true
        }
      ]
      dependsOn = [
        {
          containerName = "s3-restore"
          condition     = "SUCCESS"
        }
      ]
      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.openab.name
          "awslogs-region"        = var.aws_region
          "awslogs-stream-prefix" = "s3-sync"
        }
      }
    }
  ])
}

# ECS Service
resource "aws_ecs_service" "openab" {
  name            = "${var.project_name}-${var.bot_name}"
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.openab.arn
  desired_count   = var.desired_count
  launch_type     = "FARGATE"

  enable_execute_command = var.enable_exec

  network_configuration {
    subnets          = aws_subnet.public[*].id
    security_groups  = [aws_security_group.ecs_tasks.id]
    assign_public_ip = true
  }

  capacity_provider_strategy {
    capacity_provider = "FARGATE_SPOT"
    weight            = 1
    base              = 1
  }

  # Ignore task definition changes for manual deployments
  lifecycle {
    ignore_changes = [task_definition]
  }
}
