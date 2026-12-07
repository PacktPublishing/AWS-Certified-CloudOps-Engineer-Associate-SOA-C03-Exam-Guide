# Chapter 6 - sub-stack deployment order

Optional; the book builds the lab network in the console. Deploy in this order (each is an
independent stack; pass outputs as parameters):

1. `01-vpc.yaml` - ch06-lab-vpc, subnets, internet gateway, public and private route tables
2. `02-endpoint.yaml` - ch06-lab-s3 gateway endpoint + ch06-lab-ssm / ch06-lab-ssmmessages interface endpoints (no NAT)

## Dependency edges

- `01-vpc.yaml` depends on: -
- `02-endpoint.yaml` depends on: 01-vpc.yaml (VpcId, PrivateSubnetId, PrivateRtId)

The instance role and the ch06-lab-private instance are only in the parent `template.yaml`
(`CreateInstance=true`), or you create them in the console as in the book.
