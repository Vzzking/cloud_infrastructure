## What changed

- Describe infra or policy changes briefly.

## Security checklist

- [ ] No secrets were committed.
- [ ] `stack.yaml` contains no sensitive values.
- [ ] CI logs do not print sensitive output.
- [ ] Changes to `.github/workflows` were reviewed by code owners.
- [ ] Branch protection and environment approvals remain enabled.

## Validation

- [ ] `tofu fmt -check -recursive`
- [ ] `tofu init -backend=false`
- [ ] `tofu validate`
- [ ] `tofu plan` reviewed (for protected branches/environments)
