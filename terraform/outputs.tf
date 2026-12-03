output "webhook_url" {
  description = "Paste this URL into the GitHub App Webhook URL setting."
  value       = "${trimsuffix(google_cloudfunctions2_function.webhook.service_config[0].uri, "/")}/"

  depends_on = [google_cloud_run_service_iam_member.webhook]
}
