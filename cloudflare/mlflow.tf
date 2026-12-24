# Files of MLflow: every trained model, and what its runs saved. Scores and parameters are in its
# database.
resource "cloudflare_r2_bucket" "mlflow" {
  account_id    = var.account_id
  name          = "stock-prediction-mlflow"
  location      = "apac"
  storage_class = "Standard" # the free tier does not cover InfrequentAccess

  lifecycle {
    # R2 has no versioning, so a deleted bucket cannot be recovered
    prevent_destroy = true
  }
}
