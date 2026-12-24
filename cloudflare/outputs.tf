output "dvc_remote_url" {
  description = "For: dvc remote add -d storage <url>"
  value       = "s3://${cloudflare_r2_bucket.dvc.name}"
}
