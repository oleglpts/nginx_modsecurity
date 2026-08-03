#!/bin/bash

# Build Web Application Firewall
#
# Usage: ./docker_build.sh alpine_version nginx_version modsecurity_nginx_version rules_version revision
# Example: ./docker_build.sh 3.24.1 1.31.3 1.0.4 4.21.0 1
#

docker login && docker build --build-arg alpine_version=$1 --build-arg nginx_version=$2 \
--build-arg modsecurity_nginx_version=$3 --build-arg rules_version=$4 -f Dockerfile \
--provenance "mode=max" --sbom=true --no-cache \
--push -t slacktomcat/nginx_modsecurity:$1-$2-$3-$4-$5 .
