"""CheckRecentReboot - CloudOps Book, Chapter 4 ("Designing a graduated remediation workflow").

Called by the first state of remediation-state-machine.asl.json. Reads and writes a small
DynamoDB table of recent reboots and returns recentlyRebooted as true or false. When it returns
false, it records the reboot the workflow is about to make, so a second alarm within the hour
escalates instead of rebooting again. Items expire through DynamoDB TTL (attribute expiresAt).

Environment: TABLE_NAME (default remediation-reboots), WINDOW_SECONDS (default 3600).
"""
import os
import time

import boto3
from botocore.exceptions import ClientError

table = boto3.resource("dynamodb").Table(os.environ.get("TABLE_NAME", "remediation-reboots"))
WINDOW = int(os.environ.get("WINDOW_SECONDS", "3600"))


def lambda_handler(event, context):
    instance_id = event["instanceId"]
    now = int(time.time())
    try:
        table.put_item(
            Item={"instanceId": instance_id, "rebootedAt": now, "expiresAt": now + WINDOW},
            ConditionExpression="attribute_not_exists(instanceId) OR rebootedAt < :cutoff",
            ExpressionAttributeValues={":cutoff": now - WINDOW},
        )
        return {"instanceId": instance_id, "recentlyRebooted": False}
    except ClientError as err:
        if err.response["Error"]["Code"] == "ConditionalCheckFailedException":
            return {"instanceId": instance_id, "recentlyRebooted": True}
        raise
