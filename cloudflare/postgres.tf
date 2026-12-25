# Backups of the databases in the cluster, one folder per database. Not in the bucket of the
# application, so that its token cannot delete them.
resource "cloudflare_r2_bucket" "postgres" {
  account_id    = var.account_id
  name          = "stock-prediction-postgres"
  location      = "apac"
  storage_class = "Standard" # the free tier does not cover InfrequentAccess

  lifecycle {
    # R2 has no versioning, so a deleted bucket cannot be recovered
    prevent_destroy = true
  }
}
