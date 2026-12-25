# What the daily pipeline used and produced, one folder per session: prices, features, predictions.
resource "cloudflare_r2_bucket" "daily" {
  account_id    = var.account_id
  name          = "stock-prediction-daily"
  location      = "apac"
  storage_class = "Standard" # the free tier does not cover InfrequentAccess

  lifecycle {
    # R2 has no versioning, so a deleted bucket cannot be recovered
    prevent_destroy = true
  }
}
