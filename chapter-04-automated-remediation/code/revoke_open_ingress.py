"""RevokeOpenIngress - CloudOps Book, Chapter 4 ("Writing a remediation function").

Invoked by an EventBridge rule that matches AuthorizeSecurityGroupIngress through CloudTrail
(see sg-open-ingress-pattern.json). Revokes only the rules that the event just added, and only
those open to 0.0.0.0/0 or ::/0. Idempotent: if a retry or an archive replay finds the rule
already gone, it logs that and exits normally. Logs who made the change for the audit record.
"""
import json
import logging

import boto3
from botocore.exceptions import ClientError

logger = logging.getLogger()
logger.setLevel(logging.INFO)
ec2 = boto3.client("ec2")

OPEN_CIDRS = {"0.0.0.0/0", "::/0"}


def lambda_handler(event, context):
    detail = event.get("detail", {})
    actor = detail.get("userIdentity", {}).get("arn", "unknown")
    rules = (
        (detail.get("responseElements") or {})
        .get("securityGroupRuleSet", {})
        .get("items", [])
    )
    revoked = []
    for rule in rules:
        if rule.get("isEgress"):
            continue
        cidr = rule.get("cidrIpv4") or rule.get("cidrIpv6")
        if cidr not in OPEN_CIDRS:
            continue
        group_id = rule["groupId"]
        rule_id = rule["securityGroupRuleId"]
        try:
            ec2.revoke_security_group_ingress(GroupId=group_id, SecurityGroupRuleIds=[rule_id])
            revoked.append(rule_id)
            logger.info(json.dumps({"action": "revoked", "groupId": group_id,
                                    "ruleId": rule_id, "cidr": cidr, "changedBy": actor}))
        except ClientError as err:
            if err.response["Error"]["Code"] == "InvalidSecurityGroupRuleId.NotFound":
                logger.info(json.dumps({"action": "already-gone", "groupId": group_id,
                                        "ruleId": rule_id, "changedBy": actor}))
                continue
            raise
    return {"revoked": revoked}
