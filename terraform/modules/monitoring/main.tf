# =====================================================================
# 1. Log groups that Docker writes into
# =====================================================================
resource "aws_cloudwatch_log_group" "app" {
  name              = "/${var.project_name}/app"
  retention_in_days = var.log_retention_days
}

resource "aws_cloudwatch_log_group" "redis" {
  name              = "/${var.project_name}/redis"
  retention_in_days = var.log_retention_days
}

# =====================================================================
# 2. Alert channel: an SNS topic with your email subscribed
# =====================================================================
resource "aws_sns_topic" "alerts" {
  name = "${var.project_name}-alerts"
}

resource "aws_sns_topic_subscription" "alerts_email" {
  topic_arn = aws_sns_topic.alerts.arn
  protocol  = "email"
  endpoint  = var.alert_email
}

# =====================================================================
# 3. Count real incoming requests from the access log (health checks excluded)
# =====================================================================
resource "aws_cloudwatch_log_metric_filter" "requests" {
  name           = "${var.project_name}-requests"
  log_group_name = aws_cloudwatch_log_group.app.name

  # Access-log lines ("HTTP/1"), but not lines for /health or /health/deep
  pattern = "\"HTTP/1\" -\"/health\""

  metric_transformation {
    name          = "RequestCount"
    namespace     = "${var.project_name}/App"
    value         = "1"
    default_value = "0"
    unit          = "Count"
  }
}

# =====================================================================
# 4. Email when there have been no requests for a while (never stops anything)
# =====================================================================
locals {
  periods = var.idle_minutes / 5 # 5-minute buckets
}

resource "aws_cloudwatch_metric_alarm" "no_requests" {
  alarm_name        = "${var.project_name}-no-incoming-requests"
  alarm_description = "No incoming requests reached the app for ${var.idle_minutes} minutes."

  namespace   = "${var.project_name}/App"
  metric_name = "RequestCount"

  statistic           = "Sum"
  period              = 300
  evaluation_periods  = local.periods
  datapoints_to_alarm = local.periods
  comparison_operator = "LessThanThreshold"
  threshold           = 1

  # No data at all (server down, logging broken) should also raise the alarm
  treat_missing_data = "breaching"

  alarm_actions = [aws_sns_topic.alerts.arn]
  ok_actions    = [aws_sns_topic.alerts.arn] # also email when traffic returns
}
