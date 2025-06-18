#!/usr/bin/env bash
set -euo pipefail

# Ensure we’re in the repo root
cd "$(dirname "$0")"

# Alias kubectl to microk8s kubectl
kubectl() {
  microk8s kubectl "$@"
}

echo "✅ Using MicroK8s for kubectl commands"

# 1) Create the namespace (idempotent)
kubectl create namespace mini-tv --dry-run=client -o yaml | kubectl apply -f -

# 2) Deploy Postgres Secret, StatefulSet, Service
kubectl apply -n mini-tv -f k8s/postgres-secret.yaml
kubectl apply -n mini-tv -f k8s/postgres-statefulset.yaml
kubectl apply -n mini-tv -f k8s/postgres-service.yaml

# 3) Wait for Postgres to be ready
echo "⏱ Waiting for Postgres to come up..."
kubectl rollout status statefulset/postgres -n mini-tv

# 4) Initialize schema & seed data
echo "📋 Applying database schema..."
kubectl exec -n mini-tv statefulset/postgres -- \
  psql -U tv_user -d mini_tv -f /db/db_schema.sql

echo "🌱 Seeding initial data..."
kubectl exec -n mini-tv statefulset/postgres -- \
  psql -U tv_user -d mini_tv -f /db/seed_data.sql

# 5) Deploy the API
kubectl apply -n mini-tv -f k8s/api-deployment.yaml
kubectl apply -n mini-tv -f k8s/api-service.yaml

# 6) (Optional) Ingress
if [ -f k8s/ingress.yaml ]; then
  kubectl apply -n mini-tv -f k8s/ingress.yaml
fi

# 7) Wait for the API to be ready
echo "⏱ Waiting for API to roll out..."
kubectl rollout status deployment/api -n mini-tv

echo "🎉 mini-TV stack is up! 🎉"
kubectl get all -n mini-tv
