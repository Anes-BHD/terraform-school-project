#!/bin/bash
yum update -y
yum install -y nginx
systemctl enable --now nginx
echo "<h1>Terraform Cloud Project</h1><p>Host: $(hostname)</p>" > /usr/share/nginx/html/index.html
