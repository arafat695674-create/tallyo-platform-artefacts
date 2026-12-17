# Policy as code (OPA / Conftest): fail the pipeline when a planned resource
# that supports tags lacks the mandatory cost-allocation tags, or when a
# security group opens a non-HTTPS port to the whole internet.
# Usage:
#   terraform plan -out=tfplan && terraform show -json tfplan > plan.json
#   conftest test plan.json -p policy/
package main

import rego.v1

required_tags := {"environment", "service", "owner", "cost-centre"}

deny contains msg if {
	some rc in input.resource_changes
	"create" in rc.change.actions
	tags := object.get(rc.change.after, "tags_all", null)
	tags != null
	missing := required_tags - {k | some k, _ in tags}
	count(missing) > 0
	msg := sprintf("%s is missing required tags: %v", [rc.address, missing])
}

deny contains msg if {
	some rc in input.resource_changes
	rc.type == "aws_security_group_rule"
	rc.change.after.type == "ingress"
	"0.0.0.0/0" in rc.change.after.cidr_blocks
	rc.change.after.from_port != 443
	msg := sprintf("%s opens a non-HTTPS port to the internet", [rc.address])
}
