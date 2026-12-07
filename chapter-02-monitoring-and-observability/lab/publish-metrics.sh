#!/bin/bash
# CloudOps Book, Chapter 2 lab - OPTIONAL: publish the two sample QueueDepth values once.
# The book publishes them with the lab/metric-publisher.yaml stack (book step 1), which
# repeats every minute. Use this script instead if you prefer the CLI, or when you deploy
# the complete stack (lab/template.yaml) with PublishSampleData=false.
#
# Usage: ./publish-metrics.sh [app-1 value] [app-2 value]
#   ./publish-metrics.sh            -> app-1 = 85, app-2 = 20 (as in the book)
#   ./publish-metrics.sh 90 75      -> both above the default threshold of 50
set -euo pipefail
APP1="${1:-85}"
APP2="${2:-20}"
NS="CloudOpsBook/Lab1"

aws cloudwatch put-metric-data --namespace "$NS" \
  --metric-name QueueDepth --dimensions Instance=app-1 --value "$APP1" --unit Count
aws cloudwatch put-metric-data --namespace "$NS" \
  --metric-name QueueDepth --dimensions Instance=app-2 --value "$APP2" --unit Count

echo "Published QueueDepth app-1=$APP1 app-2=$APP2 to $NS."
echo "The alarms use a 1-minute period: publish again if a few minutes pass before you check."
