# Secure CI/CD Pipeline on AWS — a DevSecOps Reference Project

A complete, runnable DevSecOps environment you can stand up in an afternoon, break on
purpose to prove the security gates work, screenshot, and post on LinkedIn.

A containerized API is shipped to AWS through a GitHub Actions pipeline that enforces
**six security gates** before anything deploys — secret scanning, SAST, dependency
scanning, IaC scanning, unit tests, and container image CVE scanning — then deploys to
**AWS App Runner** using **short-lived OIDC credentials (no stored AWS keys)**. Runtime
security is covered by **CloudTrail, GuardDuty, and Security Hub**. Every control maps to
**NIST 800-53** (see [`docs/compliance-mapping.md`](docs/compliance-mapping.md)).

> Architecture diagram and flow: [`docs/architecture.md`](docs/architecture.md).

> **⚠️ Note on App Runner (Dec 2026):** AWS stopped accepting **new** App Runner
> customers on **April 30, 2026**, so an AWS account with no prior App Runner usage can
> no longer create services. In this project the pipeline, all six security gates, the
> hardened image (built, CVE-scanned, and pushed to ECR), and the Terraform IaC are
> complete and green — only the final App Runner deploy step can't run on a new account.
> AWS's own recommended replacement is **Amazon ECS**, so the **live, running** version of
> this exact pipeline is the companion repo:
> **[aws-devsecops-pipeline-ecs](https://github.com/walterdavis-engineer/aws-devsecops-pipeline-ecs)**
> (ECS Fargate in private subnets behind an ALB + AWS WAF).

---

## What this demonstrates (the resume line)

> *Designed and deployed a cloud-native DevSecOps pipeline on AWS: shift-left security
> gates (Gitleaks, Semgrep, Trivy, Checkov) in GitHub Actions, keyless OIDC deployment to
> App Runner via Terraform-provisioned least-privilege IAM, and continuous monitoring with
> CloudTrail, GuardDuty, and Security Hub — mapped to NIST 800-53 controls.*

**Skills on display:** AWS (ECR, App Runner, IAM, Secrets Manager, CloudTrail, GuardDuty,
Security Hub) · Terraform (IaC) · GitHub Actions · Docker (hardening) · OIDC federation ·
SAST/SCA/secret/IaC scanning · least-privilege IAM · compliance mapping.

---

## Cost & safety

- Built to sit **near the AWS Free Tier**. App Runner at 0.25 vCPU / 0.5 GB costs a few
  cents/hour only while running; ECR storage is pennies. GuardDuty/Security Hub/CloudTrail
  are **not free** but small — they stay **off** (`enable_security_services = false`) until
  you want the monitoring screenshots.
- **Tear everything down when done** (Phase 8). A `terraform destroy` removes it all.
- Set a billing alarm first (Phase 0). Budget estimate while running: **well under $5** for
  a day of building and screenshotting if you destroy afterward.

---

## Prerequisites

| Tool | Check |
|------|-------|
| AWS account (your own) | can log into the console |
| AWS CLI v2 | `aws --version` |
| Terraform ≥ 1.6 | `terraform -version` |
| Docker Desktop | `docker version` |
| Git + a GitHub account | `git --version` |
| Python 3.12 (to run the app locally) | `python --version` |

Configure the CLI once with an IAM user/SSO profile that can create IAM, ECR, App Runner,
Secrets Manager, and (optionally) GuardDuty/SecurityHub/CloudTrail resources:

```powershell
aws configure
```

---

## Repo layout

```
aws-devsecops-pipeline/
├─ app/                      # Flask API + unit tests
│  ├─ app.py
│  ├─ requirements.txt
│  └─ test_app.py
├─ Dockerfile               # non-root, slim, healthcheck, gunicorn
├─ infra/                   # Terraform: ECR, OIDC, IAM, App Runner, Secrets, monitoring
│  ├─ versions.tf  variables.tf  main.tf  security.tf  outputs.tf  example.tfvars
├─ .github/workflows/
│  └─ pipeline.yml          # the DevSecOps pipeline (6 gates + deploy)
├─ .checkov.yaml            # documented IaC-scan triage list
└─ docs/
   ├─ architecture.md
   └─ compliance-mapping.md
```

---

## Phase 0 — Guardrails (5 min)

1. In the AWS console → **Billing → Budgets**, create a **$5 monthly budget** with an email
   alert at 80%. (Cheap insurance.)
2. Pick a region and keep it consistent (`us-east-1` used throughout).

## Phase 1 — Run the app locally (10 min)

```powershell
cd aws-devsecops-pipeline
python -m venv .venv; .\.venv\Scripts\Activate.ps1
pip install -r app/requirements.txt pytest
pytest -q app
python app/app.py
```

Visit http://localhost:8080/ and http://localhost:8080/health. Then build the container:

```powershell
docker build -t devsecops-demo:local .
docker run --rm -p 8080:8080 devsecops-demo:local
```

**📸 Screenshot:** the app responding + `docker build` succeeding.

## Phase 2 — Push to GitHub (5 min)

Create a new **public** GitHub repo named `aws-devsecops-pipeline` (public lets the free
scanners and the GitHub Security tab work without extra setup). Then:

```powershell
git init
git add .
git commit -m "Initial DevSecOps pipeline"
git branch -M main
git remote add origin https://github.com/YOUR_USERNAME/aws-devsecops-pipeline.git
git push -u origin main
```

The pipeline will run and **the deploy job will fail** (AWS secrets not set yet) — expected.
The five security gates should pass.

## Phase 3 — Provision AWS: first apply (15 min)

```powershell
cd infra
Copy-Item example.tfvars terraform.tfvars
```

Edit `terraform.tfvars` — set `github_repo = "YOUR_USERNAME/aws-devsecops-pipeline"`, leave
`create_app_runner = false` and `enable_security_services = false` for now.

```powershell
terraform init
terraform validate
terraform apply
```

This creates ECR, the GitHub OIDC provider, the least-privilege deploy role, the App Runner
IAM roles, and the Secrets Manager secret. Note the outputs — you'll need
`ecr_repository_url` and `github_actions_role_arn`.

## Phase 4 — Seed the first image (10 min)

App Runner needs an image to exist before it can start. Build and push one manually
(replace `<ECR_URL>` with the `ecr_repository_url` output and `<ACCOUNT>`/region accordingly):

```powershell
aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin <ACCOUNT>.dkr.ecr.us-east-1.amazonaws.com
docker build -t <ECR_URL>:latest ..
docker push <ECR_URL>:latest
```

Now create the service — flip the flag and apply again:

```powershell
terraform apply -var="create_app_runner=true"
```

Grab the `app_url` and `app_runner_service_arn` outputs.

**📸 Screenshot:** the App Runner service **Running**, and the live HTTPS `app_url` in a
browser. Also the ECR image with its **scan results**.

## Phase 5 — Wire up keyless deploys (10 min)

In GitHub → repo → **Settings → Secrets and variables → Actions**, add two secrets:

| Secret | Value (from `terraform output`) |
|--------|----------------------------------|
| `AWS_DEPLOY_ROLE_ARN` | `github_actions_role_arn` |
| `APP_RUNNER_SERVICE_ARN` | `app_runner_service_arn` |

> Note: these are ARNs/resource identifiers, **not credentials**. There is no AWS access
> key anywhere in this project — that's the point.

Make a trivial change (e.g. bump `APP_VERSION` in `app/app.py` to `1.1.0`), commit, and push:

```powershell
git commit -am "Trigger full pipeline"
git push
```

Watch the **Actions** tab: all six gates pass, the image is built and CVE-scanned, pushed to
ECR, and App Runner rolls it out. Refresh `app_url` to see the new version.

**📸 Screenshot:** the full green pipeline graph (6 jobs) — this is your hero image.

## Phase 6 — Prove the gates actually work (the best content) (15 min)

Security gates are only credible if you show them *catching* something. Do one or more on a
branch so `main` stays clean:

```powershell
git checkout -b break-it
```

- **Secret scan:** add a line like `AWS_SECRET_ACCESS_KEY = "AKIA...FAKE..."` to a file →
  Gitleaks fails. **📸**
- **Dependency scan:** pin a known-vulnerable version in `app/requirements.txt`
  (e.g. `Flask==0.12.2`) → Trivy fails with the CVE listed. **📸**
- **IaC scan:** in `infra/security.tf`, temporarily set an S3 public-access-block value to
  `false` → Checkov fails with the control ID. **📸**

Open a PR from `break-it` → the checks go **red** and block the merge. Capture that, then
close the PR / delete the branch. **Revert every change** before merging anything to `main`.

**📸 Screenshot:** a red failing check with the finding — e.g. Trivy naming the CVE.

## Phase 7 — Turn on runtime security (10 min)

```powershell
cd infra
terraform apply -var="create_app_runner=true" -var="enable_security_services=true"
```

Wait a few minutes, then in the console capture:
- **Security Hub** → Summary / Findings (AWS Foundational Security Best Practices).
- **GuardDuty** → Detector enabled.
- **CloudTrail** → your trail with **log file validation enabled**.

**📸 Screenshot:** the Security Hub posture dashboard.

## Phase 8 — Tear it down (5 min)

```powershell
cd infra
terraform destroy
```

If a scan ran against images, empty the ECR repo first (the lifecycle policy + `destroy`
usually handle it; delete leftover images in the console if `destroy` complains). Confirm in
**Billing** that nothing lingers. Optionally disable Security Hub/GuardDuty in the console if
Terraform left them (they're account-level).

---

## Your screenshot shot-list (for the post)

1. The green 6-job pipeline graph. ← hero
2. A gate catching a real issue (red check + CVE/secret name).
3. The live HTTPS app URL.
4. App Runner service "Running" + ECR scan-on-push results.
5. Security Hub posture dashboard.
6. GitHub repo **Settings → Secrets** showing only ARNs, captioned "no AWS keys — OIDC."

The LinkedIn post draft and caption ideas are in [`LINKEDIN.md`](LINKEDIN.md).

---

## Troubleshooting

- **`terraform apply` fails creating App Runner: "image not found"** — you skipped the
  Phase 4 manual push, or `create_app_runner` was set true on the first apply.
- **OIDC `AssumeRoleWithWebIdentity` denied** — `github_repo` in tfvars must exactly match
  `owner/repo`, and the deploy job only runs on `main` (the trust policy is branch-scoped).
- **Trivy fails on the base image** — rebuild; `python:3.12-slim` is patched regularly.
  `ignore-unfixed: true` already filters out vulns with no available fix.
- **Checkov fails on a check not in `.checkov.yaml`** — read the finding; either fix the
  Terraform (preferred) or add the ID with a justification comment.
- **Semgrep registry timeout** — re-run the job; `--config auto` fetches rules at runtime.

## Extending it (stretch goals to mention as "next steps")

- Swap App Runner for **ECS Fargate behind an ALB + WAF**.
- Add **OWASP ZAP** as a DAST stage against the running URL.
- Add **AWS Config** conformance packs for continuous compliance.
- Route GuardDuty/Security Hub findings to **SNS → Slack/email**.
- Sign images with **cosign** and enforce at deploy (supply-chain / SLSA).
