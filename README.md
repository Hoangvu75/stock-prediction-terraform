# Stock Prediction Terraform

Cloud resources of [stock-prediction](https://github.com/Hoangvu75/stock-prediction) that live outside the
Kubernetes cluster. What runs inside the cluster is in
[stock-prediction-gitops](https://github.com/Hoangvu75/stock-prediction-gitops).

| Stack | Manages |
|---|---|
| `cloudflare/` | Private R2 buckets: `stock-prediction-dvc`, the remote storage for DVC; `stock-prediction-mlflow`, the files of MLflow; `stock-prediction-postgres`, the backups of the databases; `stock-prediction-daily`, the prices, features and predictions of each session |

Each stack has its own state in the R2 bucket `stock-prediction-tfstate`. R2 also holds the lock, so two people
cannot apply at the same time.

## Change something

Open a pull request. Nobody runs `apply` by hand:

| When | What runs | Fails when |
|---|---|---|
| Pull request | Format, `validate`, tflint, shellcheck, gitleaks | One of them finds something |
| Pull request | `plan`, shown in a comment | The plan cannot be made, or it deletes or replaces a resource |
| Merge | The checks and a new `plan`, then `apply` of exactly that plan | The same, or something is still left to change afterwards |
| Every morning | `plan` | Cloudflare differs from `main`: somebody changed it by hand, or an apply failed |

A pull request that fails cannot be merged. GitHub sends an email when a run after a merge or in the morning
fails. To repeat an apply, run the workflow **Terraform** by hand on `main`.

**The pipeline never deletes anything.** To delete a resource, run `./tf.sh cloudflare apply` on your machine after
a review, and then merge the change.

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

5. Give the workflow its credentials. Pull requests get a token that can only read, because their code runs before
   anyone has reviewed it. The token that can write is in the environment `apply`, which only `main` can use.

   Create a second token, with **Admin Read only**, and put its values in
   `~/.config/stock-prediction/cloudflare-readonly.env`, with the same four names. Then:

   ```sh
   repo=Hoangvu75/stock-prediction-terraform
   gh secret set --repo $repo --env-file ~/.config/stock-prediction/cloudflare-readonly.env
   gh secret set --repo $repo --env apply --env-file ~/.config/stock-prediction/cloudflare.env
   ```

## Run Terraform on your machine

`tf.sh` loads the credentials and runs Terraform in one stack, for example to look at a plan before pushing:

```sh
./tf.sh cloudflare init
./tf.sh cloudflare plan
```

## Rules

- **No secrets here.** Neither credentials nor state files are committed, and no workflow uploads a plan or state: in
  a public repository, anyone can download an artifact.
- **Terraform does not create API tokens.** It would need permission to create any token in the account, and the new
  secret would end up in the state. Tokens are created in the dashboard.
- **DVC shares this token for now**, on one developer machine. Before it is used inside the cluster, it gets its own
  token, limited to reading and writing objects in `stock-prediction-dvc`.
- **The buckets cannot be destroyed by Terraform** (`prevent_destroy`), because R2 has no versioning.
