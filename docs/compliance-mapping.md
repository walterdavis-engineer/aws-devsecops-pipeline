# NIST 800-53 Control Mapping

One reason this project is worth posting: every control in it maps to a recognized
security framework. That language matters for federal / defense-adjacent work
(FedRAMP, CMMC, RMF all derive from NIST SP 800-53). This is the table that turns
"I built a pipeline" into "I implemented auditable security controls."

| # | What the project does | Tool / AWS service | NIST 800-53 control |
|---|------------------------|--------------------|---------------------|
| 1 | Block hardcoded secrets before merge | Gitleaks | IA-5 (Authenticator Mgmt), SA-15 |
| 2 | Static analysis of application code | Semgrep | SA-11 (Developer Testing), SA-15 |
| 3 | Scan dependencies for known CVEs | Trivy (filesystem) | RA-5 (Vulnerability Scanning), SI-2 |
| 4 | Scan infrastructure-as-code for misconfig | Checkov | CM-6 (Config Settings), CM-2 |
| 5 | Scan the built container image for CVEs | Trivy (image) + ECR scan | RA-5, SI-2 (Flaw Remediation) |
| 6 | No long-lived cloud keys in CI | GitHub OIDC → IAM role | IA-2, IA-5, AC-3 |
| 7 | Least-privilege deploy identity (repo+branch scoped) | IAM trust policy | AC-6 (Least Privilege), AC-3 |
| 8 | Run container as non-root, minimal base | Hardened Dockerfile | CM-7 (Least Functionality), SC-2 |
| 9 | Secrets pulled at runtime, never baked in | AWS Secrets Manager | IA-5, SC-28 (Protection at Rest) |
| 10 | Tamper-evident audit log of all API calls | CloudTrail (log file validation) | AU-2, AU-12, AU-9 |
| 11 | Continuous threat detection | GuardDuty | SI-4 (System Monitoring), IR-4 |
| 12 | Aggregated posture vs. AWS best practices | Security Hub (FSBP) | CA-7 (Continuous Monitoring), RA-5 |
| 13 | Encryption at rest (images, logs, secrets) | ECR / S3 / Secrets Mgr SSE | SC-28 |
| 14 | Encryption in transit | App Runner managed HTTPS | SC-8 (Transmission Confidentiality) |

**Talking point for the post:** "Shift-left" means gates 1–5 run on every pull request,
so insecure code never reaches the main branch — and gates 10–12 provide the continuous
monitoring that RMF (Risk Management Framework) requires *after* deployment. The pipeline
covers both halves of the control lifecycle.
