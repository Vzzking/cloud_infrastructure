# Cloud Infrastructure (OpenTofu + OCI Free Tier + Cloudflare)

Публичный шаблон инфраструктуры для запуска в своем приватном форке.

- OpenTofu + Oracle Cloud Free Tier (ARM A1 Flex).
- Cloudflare DNS записи через YAML-конфиг.
- Безопасный CI: проверки на PR, deploy только в `main`.
- Vault (OIDC) опционально, с fallback на GitHub Secrets.

## Quick start (fork-and-run)

1. Форкни репозиторий в приватный.
2. Скопируй `stack.example.yaml` в `stack.yaml`.
3. В `stack.yaml` задай только топологию (инстансы/DNS), без секретов.
4. Добавь секреты в GitHub:
   - либо в `Settings -> Secrets and variables -> Actions`,
   - либо в Vault (рекомендовано).
5. Настрой `Environment` с именем `production` и required approval.
6. Пуш в `main` -> CI выполнит `plan/apply`.

## YAML-first конфиг

Вся инфраструктурная топология описывается в `stack.yaml`.

```yaml
network:
  vcn_cidr: "10.0.0.0/16"
  subnet_cidr: "10.0.1.0/24"
  ssh_allowed_cidrs: ["0.0.0.0/0"]
  enable_icmp: true

instances:
  web-1:
    shape: "VM.Standard.A1.Flex"
    ocpus: 2
    memory_gbs: 12
    assign_public_ip: true
    hostname_label: "web1"

dns:
  enabled: true
  records:
    - name: "web-1"
      type: "A"
      instance: "web-1"
      proxied: true
      ttl: 1
```

## Секреты

### Вариант A: GitHub Secrets (быстрый старт)

Добавь секреты:

- `OCI_TENANCY_OCID`
- `OCI_USER_OCID`
- `OCI_FINGERPRINT`
- `OCI_PRIVATE_KEY`
- `OCI_REGION`
- `OCI_COMPARTMENT_OCID`
- `OCI_STATE_BUCKET`
- `OCI_STATE_NAMESPACE`
- `CLOUDFLARE_API_TOKEN`
- `CLOUDFLARE_ZONE_ID`
- `SSH_PUBLIC_KEY` (optional)

### Вариант B: Vault (рекомендовано)

Workflow поддерживает чтение из Vault через OIDC (JWT). Нужны секреты:

- `VAULT_ADDR` (например `https://vault.example.com`)
- `VAULT_ROLE` (роль для GitHub OIDC)
- `VAULT_KV_PATH` (например `kv/data/cloud/production`)

Ключи в Vault должны называться так же, как переменные выше
(`OCI_TENANCY_OCID`, `CLOUDFLARE_API_TOKEN`, и т.д.).

Если Vault не настроен, workflow автоматически берет значения из GitHub Secrets.

## Локальная разработка

Скопируй `.env.example` в `.env` и заполни своими значениями:

```bash
cp .env.example .env
cp stack.example.yaml stack.yaml
set -a && source .env && set +a

tofu init \
  -backend-config="bucket=${OCI_STATE_BUCKET}" \
  -backend-config="namespace=${OCI_STATE_NAMESPACE}" \
  -backend-config="region=${OCI_REGION}" \
  -backend-config="key=terraform.tfstate"

tofu fmt -check -recursive
tofu validate
tofu plan
```

## Безопасность

- PR workflow не использует секреты: только `fmt`, `init -backend=false`, `validate`.
- Deploy разрешен только для `push` в `main`.
- `production` environment можно защитить ручным approval.
- Все чувствительные Terraform переменные/outputs помечены как `sensitive`.
- CI включает отдельный security workflow (`gitleaks` + `tfsec`).
- Origin lockdown включен по умолчанию: ingress на origin-порты (80/443) разрешен только с Cloudflare IP ranges.
- DNS записи принудительно должны быть `proxied: true` (иначе `tofu plan/apply` завершится ошибкой).

## Рекомендуемые GitHub настройки

- Branch protection/ruleset для `main`:
  - Require pull request
  - Require status checks
  - Require conversation resolution
  - Disallow force push
- Actions:
  - default `GITHUB_TOKEN` minimum permissions
  - allow только trusted actions
- Обнови `.github/CODEOWNERS` под свой username/team.

## Структура

- `locals.tf` — загрузка YAML и defaults.
- `main.tf` — OCI ресурсы (network + instances).
- `cloudflare.tf` — DNS записи из YAML.
- `variables.tf` / `outputs.tf` — входы/выходы.
- `stack.example.yaml` — пример YAML-топологии.
- `.env.example` — локальные переменные (пример).
- `.github/workflows/tofu.yml` — CI deploy pipeline.
- `.github/workflows/security.yml` — security scanning.
- `SECURITY.md` — security policy.

## Защита origin (CDN-only)

Чтобы origin не светился напрямую:

1. Оставь `network.lock_origin_to_cloudflare: true` в `stack.yaml`.
2. Не отключай `proxied: true` у DNS записей.
3. Не открывай `ssh_allowed_cidrs` на `0.0.0.0/0` (лучше VPN/office CIDR или bastion).
4. Не публикуй `instance_public_ips` из CI в артефакты/логи.

Пример:

```yaml
network:
  lock_origin_to_cloudflare: true
  origin_tcp_ports: [80, 443]
  ssh_allowed_cidrs: []

dns:
  records:
    - name: "web-1"
      type: "A"
      instance: "web-1"
      proxied: true
```

Для DNS есть два способа привязки к серверу:

- `instance: "web-1"` -> берется `public_ip` инстанса `web-1`.
- `content: "$web-1"` -> placeholder-стиль, автоматически резолвится в `public_ip` инстанса `web-1`.

Если указать `content` без `$` (например IP), будет использовано буквальное значение.
