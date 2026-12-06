resource "google_cloud_run_v2_service" "hr_server" {
  name     = "hr-server"
  location = var.region

  template {
    service_account = google_service_account.hr_server.email

    scaling {
      max_instance_count = 1
    }

    containers {
      image = "us-central1-docker.pkg.dev/wi-lab/wi-lab/hr-server:v1"

      ports {
        container_port = 8080
      }
    }
  }

  depends_on = [
    google_project_service.cloud_run,
    google_artifact_registry_repository.containers,
  ]
}

resource "google_cloud_run_v2_service_iam_member" "client_invokes_server" {
  project  = var.project_id
  location = google_cloud_run_v2_service.hr_server.location
  name     = google_cloud_run_v2_service.hr_server.name
  role     = "roles/run.invoker"
  member   = "serviceAccount:${google_service_account.hr_client.email}"
}

output "hr_server_url" {
  value = google_cloud_run_v2_service.hr_server.uri
}
