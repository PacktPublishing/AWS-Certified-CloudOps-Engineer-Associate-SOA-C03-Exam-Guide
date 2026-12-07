SELECT accountId, awsRegion, resourceId
WHERE resourceType = 'AWS::EC2::Volume'
  AND configuration.encrypted = false
