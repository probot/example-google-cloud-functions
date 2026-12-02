resource "google_project_service" "required" {
  for_each = toset([
    "artifactregistry.googleapis.com",
    "cloudbuild.googleapis.com",
    "cloudfunctions.googleapis.com",
    "iam.googleapis.com",
    "logging.googleapis.com",
    "run.googleapis.com",
    "secretmanager.googleapis.com",
    "storage.googleapis.com",
  ])

  project            = var.project_id
  service            = each.value
  disable_on_destroy = false
}

data "archive_file" "function" {
  type        = "zip"
  output_path = "${path.module}/function-source.zip"

  source {
    content  = file("${path.module}/../function.js")
    filename = "function.js"
  }
  source {
    content  = file("${path.module}/../app.js")
    filename = "app.js"
  }
  source {
    content  = file("${path.module}/../package.json")
    filename = "package.json"
  }
  source {
    content  = file("${path.module}/../package-lock.json")
    filename = "package-lock.json"
  }
}

resource "google_storage_bucket" "source" {
  name                        = "${var.project_id}-${var.function_name}-source"
  location                    = var.region
  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"

  depends_on = [google_project_service.required]
}

resource "google_storage_bucket_object" "source" {
  name   = "function-${data.archive_file.function.output_sha256}.zip"
  bucket = google_storage_bucket.source.name
  source = data.archive_file.function.output_path
}

resource "google_service_account" "runtime" {
  account_id   = "${var.function_name}-runtime"
  display_name = "Probot function runtime"

  depends_on = [google_project_service.required]
}

resource "google_service_account" "build" {
  account_id   = "${var.function_name}-build"
  display_name = "Probot function builder"

  depends_on = [google_project_service.required]
}

resource "google_project_iam_member" "build" {
  project = var.project_id
  role    = "roles/cloudbuild.builds.builder"
  member  = "serviceAccount:${google_service_account.build.email}"
}

resource "google_secret_manager_secret_iam_member" "runtime" {
  for_each = toset([var.private_key_secret_id, var.webhook_secret_id])

  project   = var.project_id
  secret_id = each.value
  role      = "roles/secretmanager.secretAccessor"
  member    = "serviceAccount:${google_service_account.runtime.email}"
}

# IAM grants are eventually consistent; without this delay the first build can
# fail because the build account cannot yet read the staged source.
resource "time_sleep" "iam_propagation" {
  create_duration = "60s"

  triggers = {
    build_member   = google_project_iam_member.build.id
    runtime_member = join(",", sort([for m in google_secret_manager_secret_iam_member.runtime : m.id]))
  }
}

resource "google_cloudfunctions2_function" "webhook" {
  name     = var.function_name
  location = var.region

  build_config {
    runtime         = "nodejs22"
    entry_point     = "probotApp"
    service_account = google_service_account.build.id

    source {
      storage_source {
        bucket = google_storage_bucket.source.name
        object = google_storage_bucket_object.source.name
      }
    }
  }

  service_config {
    available_memory               = "256M"
    timeout_seconds                = 60
    max_instance_count             = 3
    ingress_settings               = "ALLOW_ALL"
    all_traffic_on_latest_revision = true
    service_account_email          = google_service_account.runtime.email

    environment_variables = {
      APP_ID   = var.app_id
      NODE_ENV = "production"
    }

    secret_environment_variables {
      key        = "PRIVATE_KEY"
      project_id = var.project_id
      secret     = var.private_key_secret_id
      version    = var.private_key_secret_version
    }

    secret_environment_variables {
      key        = "WEBHOOK_SECRET"
      project_id = var.project_id
      secret     = var.webhook_secret_id
      version    = var.webhook_secret_version
    }
  }

  depends_on = [time_sleep.iam_propagation]
}

resource "google_cloud_run_service_iam_member" "webhook" {
  project  = var.project_id
  location = var.region
  service  = google_cloudfunctions2_function.webhook.name
  role     = "roles/run.invoker"
  member   = "allUsers"
}
