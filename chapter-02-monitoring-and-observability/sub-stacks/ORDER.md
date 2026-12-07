# Chapter 2 - sub-stack deployment order

Deploy in this order. Each file is an independent stack; pass outputs as parameters.

1. `01-alarms.yaml` - the two QueueDepth metric alarms (`queue-depth-app-1`, `queue-depth-app-2`)
   and the optional Lambda function that publishes sample data every minute.
2. `02-composite.yaml` - the `AT_LEAST` composite alarm (`queue-depth-fleet-warning`) and its
   optional SNS topic. Pass `App1AlarmName` and `App2AlarmName` from step 1 (the defaults match
   the book's names when `NamePrefix` is empty).

## Dependency edges

- `01-alarms.yaml` depends on: -
- `02-composite.yaml` depends on: 01-alarms.yaml

Delete in reverse order: a composite alarm must be deleted before the alarms in its rule.
`template.yaml` and `lab/template.yaml` deploy the same resources as one stack.
These sub-stacks split the optional complete stack. The book's lab deploys no stack: it
publishes the data with two `put-metric-data` calls and builds the alarms in the console
(see ../README.md).
