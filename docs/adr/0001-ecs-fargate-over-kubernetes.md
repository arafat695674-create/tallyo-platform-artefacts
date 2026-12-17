# ADR-0001: Run containers on ECS Fargate, not Kubernetes (for now)

Status: Accepted
Context: 12 engineers, one deployable service plus a worker and a scheduled ML job,
no dedicated platform team, one engineer currently holds all production knowledge.
Decision: Use AWS ECS on Fargate, defined in Terraform. Revisit when any trigger is met:
more than ~15 independently deployed services; a requirement for portability across
clouds; need for custom controllers/operators; a platform team of 3 or more people.
Consequences: Lower operational overhead and a smaller attack surface; some vendor lock-in
(mitigated: workloads are standard OCI images); weaker ecosystem than Kubernetes.
