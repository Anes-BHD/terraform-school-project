#!/usr/bin/env bash
# Calls the ALB several times and counts the distinct hosts that answered
# (PDF §22 "Répartition" test). Usage: scripts/check-distribution.sh <env> [requests]
set -euo pipefail
ENV="${1:?usage: $0 <dev|test|prod> [requests]}"
N="${2:-20}"
URL="$(terraform -chdir="$(dirname "$0")/../environments/${ENV}" output -raw alb_url)"
echo "Target: ${URL} (${N} requests)"
for _ in $(seq 1 "${N}"); do
  curl -s --max-time 5 "${URL}" | grep -o 'Host: [^<]*' || echo "Host: <no answer>"
done | sort | uniq -c
