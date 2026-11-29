package main

import rego.v1

good := {
	"kind": "Deployment",
	"metadata": {"name": "telemetry", "labels": {"org.bstu.course": "RSIOT", "org.bstu.variant": "06", "org.bstu.slug": "230237-v06"}},
	"spec": {"replicas": 3, "template": {"spec": {
		"securityContext": {"runAsNonRoot": true},
		"containers": [{
			"name": "telemetry",
			"image": "ghcr.io/alekasndr1/telemetry:0123456789abcdef0123456789abcdef01234567",
			"readinessProbe": {"httpGet": {"path": "/health/ready"}},
			"resources": {"requests": {"cpu": "50m", "memory": "64Mi"}, "limits": {"cpu": "250m", "memory": "128Mi"}},
		}],
	}}},
}

test_good_manifest_passes if count(deny) == 0 with input as good

test_latest_tag_denied if {
	bad := json.patch(good, [{"op": "replace", "path": "/spec/template/spec/containers/0/image", "value": "ghcr.io/alekasndr1/telemetry:latest"}])
	count(deny) == 1 with input as bad
}

test_missing_limits_denied if {
	bad := json.patch(good, [{"op": "remove", "path": "/spec/template/spec/containers/0/resources/limits"}])
	count(deny) == 2 with input as bad
}

test_wrong_replicas_denied if {
	bad := json.patch(good, [{"op": "replace", "path": "/spec/replicas", "value": 1}])
	count(deny) == 1 with input as bad
}
