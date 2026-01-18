# BigQuery dataset for the sandbox
resource "google_bigquery_dataset" "sandbox_dataset" {
  dataset_id  = "${var.sandbox_config.name}_dataset"
  project     = var.sandbox_config.project_id
  location    = var.sandbox_config.region
  description = "BigQuery dataset for sandbox ${var.sandbox_config.name}"

  # Access controls
  access {
    role          = "OWNER"
    user_by_email = google_service_account.sandbox_sa.email
  }

  access {
    role          = "WRITER"
    user_by_email = google_service_account.sandbox_sa.email
  }

  access {
    role          = "READER"
    user_by_email = google_service_account.sandbox_sa.email
  }

  # Dataset labels for organization
  labels = {
    sandbox     = var.sandbox_config.name
    environment = "sandbox"
    managed_by  = "terraform"
  }

  # Delete dataset and contents on destroy
  delete_contents_on_destroy = true
}
