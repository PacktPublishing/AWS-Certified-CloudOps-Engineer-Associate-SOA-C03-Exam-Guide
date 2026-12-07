# Chapter 11 - sub-stack deployment order

Deploy in this order (each is an independent stack; pass outputs as parameters):

1. `01-network.yaml` - VPC + subnets
2. `02-compute.yaml` - lab-alb-sg, lab-web-sg, lab-web-a, lab-web-b
3. `03-lb.yaml` - lab-alb + lab-tg + listener

## Dependency edges

- `01-network.yaml` depends on: -
- `02-compute.yaml` depends on: 01-network.yaml
- `03-lb.yaml` depends on: 01-network.yaml, 02-compute.yaml

Figure 11.25 needs all three (both lab-tg targets Healthy after a minute or two).

Parent `template.yaml` deploys the same resources as one stack for screenshots.
