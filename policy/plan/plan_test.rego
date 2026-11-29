package main

import rego.v1

namespace(actions, after) := {"resource_changes": [{
	"address": "kubernetes_namespace.stand[\"main\"]",
	"type": "kubernetes_namespace",
	"change": {"actions": actions, "after": after},
}]}

labels := {"org.bstu.course": "RSIOT", "org.bstu.variant": "06", "org.bstu.slug": "230237-v06"}

test_labelled_namespace_passes if {
	plan := namespace(["create"], {"metadata": [{"name": "gitops06", "labels": labels}]})
	count(deny) == 0 with input as plan
}

test_namespace_delete_denied if {
	count(deny) == 1 with input as namespace(["delete"], null)
}

test_unlabelled_namespace_denied if {
	plan := namespace(["create"], {"metadata": [{"name": "gitops06", "labels": {}}]})
	count(deny) == 3 with input as plan
}
