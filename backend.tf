# Backend is configured via -backend-config in CI (GitHub Actions).
# Example for local run with OCI backend:
#
# tofu init \
#   -backend-config="bucket=YOUR_BUCKET" \
#   -backend-config="namespace=YOUR_NAMESPACE" \
#   -backend-config="region=YOUR_REGION" \
#   -backend-config="key=terraform.tfstate"
