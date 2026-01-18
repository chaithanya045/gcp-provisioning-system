# Service account for the sandbox
resource "google_service_account" "sandbox_sa" {
  account_id   = "${var.sandbox_config.name}-sa"
  display_name = "Service Account for ${var.sandbox_config.name}"
  project      = var.sandbox_config.project_id
  description  = "Service account scoped to sandbox ${var.sandbox_config.name}"
}

# Grant minimal permissions to the service account
# Only permissions needed for the sandbox resources
resource "google_project_iam_member" "sandbox_sa_logging" {
  project = var.sandbox_config.project_id
  role    = "roles/logging.logWriter"
  member  = "serviceAccount:${google_service_account.sandbox_sa.email}"
}

resource "google_project_iam_member" "sandbox_sa_monitoring" {
  project = var.sandbox_config.project_id
  role    = "roles/monitoring.metricWriter"
  member  = "serviceAccount:${google_service_account.sandbox_sa.email}"
}

# Grant BigQuery permissions for the sandbox dataset
resource "google_project_iam_member" "sandbox_sa_bigquery" {
  project = var.sandbox_config.project_id
  role    = "roles/bigquery.dataEditor"
  member  = "serviceAccount:${google_service_account.sandbox_sa.email}"
}
