# Stock Prediction Terraform

Cloud resources of [stock-prediction](https://github.com/Hoangvu75/stock-prediction) that live outside the
Kubernetes cluster. What runs inside the cluster is in
[stock-prediction-gitops](https://github.com/Hoangvu75/stock-prediction-gitops).

| Stack | Manages |
|---|---|
| `cloudflare/` | Two private R2 buckets: `stock-prediction-dvc`, the remote storage for DVC, and `stock-prediction-mlflow`, the files of MLflow |

Each stack has its own state in the R2 bucket `stock-prediction-tfstate`. R2 also holds the lock, so two people
cannot apply at the same time.

## Setup

Requires Terraform 1.17 and a Cloudflare account with an R2 subscription.

1. In the Cloudflare dashboard, open **R2 object storage** → **Overview** → **Manage** next to **API Tokens**, then
   create an account API token with **Admin Read & Write**.
2. Put its values in `~/.config/stock-prediction/cloudflare.env`, readable only by you (`chmod 600`):

   ```sh
   CLOUDFLARE_ACCOUNT_ID=
   CLOUDFLARE_API_TOKEN=
   AWS_ACCESS_KEY_ID=      # R2 access key of the same token, used for the state
   AWS_SECRET_ACCESS_KEY=
   ```

3. Create the state bucket, once per account. Terraform cannot create the bucket that holds its own state.

   ```sh
   (
     set -a; source ~/.config/stock-prediction/cloudflare.env
     curl --fail-with-body "https://api.cloudflare.com/client/v4/accounts/$CLOUDFLARE_ACCOUNT_ID/r2/buckets" \
       -H "Authorization: Bearer $CLOUDFLARE_API_TOKEN" \
       --json '{"name": "stock-prediction-tfstate", "locationHint": "apac"}'
   )
   ```

4. Install the Git hooks with `uvx pre-commit install`.

## Use

`tf.sh` loads the credentials and runs Terraform in one stack:

```sh
./tf.sh cloudflare init
./tf.sh cloudflare plan
./tf.sh cloudflare apply
```

## Rules

- **No secrets here.** Neither credentials nor state files are committed.
- **Terraform does not create API tokens.** It would need permission to create any token in the account, and the new
  secret would end up in the state. Tokens are created in the dashboard.
- **DVC shares this token for now**, on one developer machine. Before it is used inside the cluster, it gets its own
  token, limited to reading and writing objects in `stock-prediction-dvc`.
- **The buckets cannot be destroyed by Terraform** (`prevent_destroy`), because R2 has no versioning.
