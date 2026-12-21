# Copy to terraform.tfvars and edit. terraform.tfvars is gitignored.

aws_region   = "us-east-1"
project_name = "copious-devsecops-demo"

# Your GitHub repo, as "owner/repo". This is the ONLY repo allowed to deploy.
github_repo   = "YOUR_GITHUB_USERNAME/aws-devsecops-pipeline"
github_branch = "main"

# First apply: false (ECR + roles only). Second apply: true (adds App Runner).
create_app_runner = false

# Turn on while you capture Security Hub / GuardDuty screenshots. Low cost, not free.
enable_security_services = false
