# Remote storage for DVC: every version of the data that a model was trained on.
# Private, as every R2 bucket is unless public access is turned on.
resource "cloudflare_r2_bucket" "dvc" {
  account_id    = var.account_id
  name          = "stock-prediction-dvc"
  location      = "apac"
  storage_class = "Standard" # the free tier does not cover InfrequentAccess

  lifecycle {
    # R2 has no versioning, so a deleted bucket cannot be recovered
    prevent_destroy = true
  }
}
