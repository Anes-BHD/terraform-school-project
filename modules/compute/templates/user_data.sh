#!/bin/bash
# Boot script (Terraform template): installs nginx, clones the web application
# from Git and serves it. Terraform fills in: app_repo_url, app_repo_ref,
# app_dir, environment.
set -uo pipefail
exec > >(tee -a /var/log/webapp-bootstrap.log) 2>&1

REPO_URL="${app_repo_url}"
REPO_REF="${app_repo_ref}"
APP_DIR="${app_dir}"
ENVIRONMENT="${environment}"
WEB_ROOT=/usr/share/nginx/html
CLONE_DIR=/opt/webapp

yum update -y
yum install -y nginx git

# Instance metadata (IMDSv2 only).
TOKEN=$(curl -s -X PUT http://169.254.169.254/latest/api/token -H "X-aws-ec2-metadata-token-ttl-seconds: 300")
meta() { curl -s -H "X-aws-ec2-metadata-token: $TOKEN" "http://169.254.169.254/latest/meta-data/$1"; }
INSTANCE_ID=$(meta instance-id)
AZ=$(meta placement/availability-zone)
HOST=$(hostname)

VERSION="none"
if [ -n "$REPO_URL" ] && git clone --depth 1 --branch "$REPO_REF" "$REPO_URL" "$CLONE_DIR" \
   && [ -f "$CLONE_DIR/$APP_DIR/index.html" ]; then
  VERSION=$(git -C "$CLONE_DIR" rev-parse --short HEAD)
  rm -rf "$WEB_ROOT"/*
  cp -r "$CLONE_DIR/$APP_DIR"/. "$WEB_ROOT"/
  rm -f "$WEB_ROOT/README.md"
else
  # Fallback page: keeps the health check and the distribution test working.
  echo "Web application not available (repository: $REPO_URL, ref: $REPO_REF)"
  echo "<h1>Terraform Cloud Project</h1><p>Host: __HOSTNAME__</p><p>Web application not available.</p>" > "$WEB_ROOT/index.html"
fi

sed -i -e "s|__HOSTNAME__|$HOST|g" \
       -e "s|__INSTANCE_ID__|$INSTANCE_ID|g" \
       -e "s|__AZ__|$AZ|g" \
       -e "s|__ENVIRONMENT__|$ENVIRONMENT|g" \
       -e "s|__APP_VERSION__|$VERSION|g" "$WEB_ROOT/index.html"

systemctl enable --now nginx
echo "Web application version $VERSION served on $HOST ($AZ)"
