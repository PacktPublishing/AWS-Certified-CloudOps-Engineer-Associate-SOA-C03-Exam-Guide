#!/bin/bash
# CloudOps Book, Chapter 2 lab - part 1, step 2: publish the two sample QueueDepth values.
# These are the two put-metric-data calls from the chapter. Run it again in part 2, step 5, so both
# alarms evaluate fresh data. (lab/metric-publisher.yaml is an optional stack that repeats
# this every minute; the complete stack lab/template.yaml publishes on its own unless
# PublishSampleData=false.)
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
