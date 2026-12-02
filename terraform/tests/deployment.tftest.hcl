mock_provider "google" {}
mock_provider "time" {}

variables {
  project_id = "probot-terraform-test"
  app_id     = "123456"
}

run "deploy_webhook" {
  command = apply

  assert {
    condition = (
      google_cloudfunctions2_function.webhook.build_config[0].entry_point == "probotApp" &&
      google_cloudfunctions2_function.webhook.build_config[0].source[0].storage_source[0].object ==
      "function-${data.archive_file.function.output_sha256}.zip"
    )
    error_message = "The deployment must invoke the existing handler and redeploy when its source changes."
  }

  assert {
    condition = (
      google_cloud_run_service_iam_member.webhook.role == "roles/run.invoker" &&
      google_cloud_run_service_iam_member.webhook.member == "allUsers" &&
      google_cloudfunctions2_function.webhook.service_config[0].ingress_settings == "ALLOW_ALL" &&
      output.webhook_url == "${trimsuffix(google_cloudfunctions2_function.webhook.service_config[0].uri, "/")}/"
    )
    error_message = "GitHub must be able to invoke the function at the output URL's root path."
  }

  assert {
    condition = (
      google_cloudfunctions2_function.webhook.service_config[0].environment_variables["APP_ID"] == var.app_id &&
      toset([
        for secret in google_cloudfunctions2_function.webhook.service_config[0].secret_environment_variables :
        secret.key
      ]) == toset(["PRIVATE_KEY", "WEBHOOK_SECRET"]) &&
      alltrue([
        for binding in google_secret_manager_secret_iam_member.runtime :
        binding.member == "serviceAccount:${google_service_account.runtime.email}"
      ]) &&
      google_service_account.runtime.account_id != google_service_account.build.account_id
    )
    error_message = "The runtime must receive the App ID and both secrets using its dedicated identity."
  }
}
