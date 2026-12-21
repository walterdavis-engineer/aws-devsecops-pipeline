# Architecture

```mermaid
flowchart LR
    subgraph DEV[Developer]
        A[git push / PR]
    end

    subgraph GH[GitHub Actions CI/CD]
        direction TB
        B1[1. Gitleaks\nsecret scan]
        B2[2. Semgrep\nSAST]
        B3[3. Trivy FS\ndependency scan]
        B4[4. Checkov\nIaC scan]
        B5[5. pytest\nunit tests]
        B6[6. Build image]
        B7[7. Trivy image\nCVE scan]
        B8[8. Push to ECR]
        B9[9. Deploy]
    end

    subgraph AWS[AWS Account]
        direction TB
        OIDC[IAM OIDC Role\nno stored keys]
        ECR[(Amazon ECR\nscan-on-push)]
        AR[AWS App Runner\nmanaged HTTPS]
        SM[Secrets Manager]
        subgraph MON[Security & Audit]
            CT[CloudTrail]
            GD[GuardDuty]
            SH[Security Hub]
        end
    end

    A --> B1 & B2 & B3 & B4 & B5
    B1 & B2 & B3 & B4 & B5 --> B6 --> B7 --> B8 --> B9
    B9 -.OIDC federation.-> OIDC
    OIDC --> ECR
    B8 --> ECR
    ECR --> AR
    SM --> AR
    AR --> CT
    CT --> SH
    GD --> SH
```

## Flow in words

1. A developer opens a PR or pushes to `main`.
2. Five security/quality gates run **in parallel**. Any failure blocks the merge/deploy.
3. On `main` only, the pipeline builds the container, scans the *image* for CVEs,
   and — only if clean — pushes it to ECR.
4. GitHub authenticates to AWS using short-lived **OIDC** tokens (there are no AWS
   access keys stored anywhere).
5. App Runner pulls the new image from ECR and performs a zero-downtime rollout
   behind a managed HTTPS endpoint.
6. The app reads its secret from Secrets Manager at runtime via a least-privilege
   instance role.
7. CloudTrail, GuardDuty, and Security Hub provide the post-deployment "Ops"
   monitoring and audit trail.

## Why these choices

- **App Runner** over EKS/ECS: cheapest and simplest fully-managed container
  runtime with built-in HTTPS — perfect for a solo demo URL. The DevSecOps
  patterns transfer directly to ECS/EKS.
- **GitHub OIDC** over access keys: the single highest-impact CI/CD security
  control. Reviewers notice immediately when there are no `AWS_ACCESS_KEY_ID`
  secrets in the repo.
- **Trivy + Semgrep + Gitleaks + Checkov**: all free, open-source, industry-standard,
  and each covers a *different* layer (deps, code, secrets, infra).
