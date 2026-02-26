# Security Policy

## Supported setup

This repository is designed to be safely used as a public OpenTofu template.

- Keep infra code public.
- Keep secrets in GitHub Secrets/Environments or HashiCorp Vault.
- Never commit real credentials, private keys, or tfstate snapshots.

## Recommended hardening

1. Enable branch protection for `main`.
2. Require pull requests and status checks.
3. Require approvals for the `production` environment.
4. Keep `GITHUB_TOKEN` permissions minimal.
5. Rotate OCI/Cloudflare credentials regularly.
6. Prefer Vault OIDC auth over long-lived static secrets.

## Secret handling rules

- `stack.yaml` must contain only non-sensitive topology/config values.
- Sensitive values belong in:
  - GitHub `Secrets` / `Environment secrets`, or
  - Vault KV values fetched at runtime.
- Mark sensitive values as `sensitive` in Terraform variables and outputs.

## Origin protection (Cloudflare)

This template is configured to reduce origin exposure:

- DNS records are expected to be proxied by Cloudflare.
- Terraform enforces `proxied=true` for Cloudflare records.
- OCI ingress for origin TCP ports is restricted to Cloudflare IPv4 ranges by default.
- SSH ingress is closed by default (`ssh_allowed_cidrs: []`).

Important limitations:

- If you disable `lock_origin_to_cloudflare`, origin may become directly reachable.
- If you allow broad SSH CIDRs, your origin IP can still be scanned/reached on SSH.
- True origin IP secrecy is strongest with Cloudflare Tunnel (no public ingress).

## Reporting vulnerabilities

If you find a security issue, do not open a public issue with exploit details.
Contact the repository owner directly and provide:

- affected file(s)/workflow(s)
- reproduction steps
- impact assessment
