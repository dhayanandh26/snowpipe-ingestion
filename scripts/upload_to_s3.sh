#!/usr/bin/env bash
# Uploads a CSV file to the S3 incoming/ folder. The S3 event triggers Snowpipe.
# Usage: ./scripts/upload_to_s3.sh <BUCKET> <FILE>
set -euo pipefail

BUCKET="${1:?Usage: $0 <BUCKET> <FILE>}"
FILE="${2:?Usage: $0 <BUCKET> <FILE>}"

aws s3 cp "$FILE" "s3://${BUCKET}/incoming/"
echo "Uploaded $FILE. Snowpipe should load it within a minute or two."
