resource "google_service_account" "hr_client" {
  account_id   = "hr-client-sa"
  display_name = "HR Client Service Account"
}

resource "google_service_account" "hr_server" {
  account_id   = "hr-server-sa"
  display_name = "HR Server Service Account"
}

output "hr_client_sa_email" {
  value = google_service_account.hr_client.email
}

output "hr_server_sa_email" {
  value = google_service_account.hr_server.email
}
