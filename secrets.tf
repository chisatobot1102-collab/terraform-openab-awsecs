resource "aws_secretsmanager_secret" "openab" {
  name                    = var.project_name
  description             = "OpenAB bot credentials"
  recovery_window_in_days = 7
}

resource "aws_secretsmanager_secret_version" "openab" {
  secret_id = aws_secretsmanager_secret.openab.id

  secret_string = jsonencode({
    DISCORD_BOT_TOKEN = var.discord_bot_token
  })
}
