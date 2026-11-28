#!/usr/bin/env bash
# Uploads the WHOLE website (all pages, css, js) to the S3 bucket on Floci (safe to run again).
#   Bucket : tour-package-web (static website hosting, index.html as the home page)
#   Open   : http://localhost:4566/tour-package-web/index.html
# Run from the project folder, after the 3 services are deployed (their URLs are in Frontend/js/*config.js):
#   bash infra/website/upload-website.sh
export AWS_PROFILE=floci AWS_PAGER="" MSYS_NO_PATHCONV=1
cd "$(dirname "$0")/../.." || exit 1

BUCKET=${WEBSITE_BUCKET:-tour-package-web}
SITE=Frontend

echo "1/3 Bucket: $BUCKET"
if aws s3api head-bucket --bucket "$BUCKET" > /dev/null 2>&1; then
  echo "   (already exists)"
else
  aws s3 mb "s3://$BUCKET" > /dev/null || exit 1
fi
aws s3 website "s3://$BUCKET" --index-document index.html > /dev/null 2>&1 || true

echo "2/3 Uploading the pages, styles and scripts"
# Each file type gets the right Content-Type, so the browser shows pages instead of downloading them
for page in "$SITE"/*.html; do
  aws s3 cp "$page" "s3://$BUCKET/$(basename "$page")" \
    --content-type "text/html; charset=utf-8" --cache-control "no-cache" > /dev/null || exit 1
  echo "   $(basename "$page")"
done
aws s3 cp "$SITE/css" "s3://$BUCKET/css" --recursive \
  --content-type "text/css; charset=utf-8" --cache-control "no-cache" > /dev/null || exit 1
# Only browser files go into the public bucket (no Dockerfile, no Docker config)
aws s3 cp "$SITE/js" "s3://$BUCKET/js" --recursive --exclude "config.docker.js" \
  --content-type "text/javascript; charset=utf-8" --cache-control "no-cache" > /dev/null || exit 1

echo "3/3 Files in the bucket:"
aws s3 ls "s3://$BUCKET" --recursive

echo ""
echo "Done. Website: http://localhost:4566/$BUCKET/index.html"