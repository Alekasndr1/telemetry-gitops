# Правила для манифестов приложения (Deployment, Rollout, Service).
package main

import rego.v1

workload if input.kind in {"Deployment", "Rollout"}

required_labels := {"org.bstu.course", "org.bstu.variant", "org.bstu.slug"}

containers contains c if {
	workload
	some c in input.spec.template.spec.containers
}

# Образ берётся только из своего реестра и помечается полным SHA коммита:
# изменяемые теги (latest и другие) не позволяют установить, какой код выполняется.
deny contains msg if {
	some c in containers
	not regex.match(`^ghcr\.io/alekasndr1/telemetry:[0-9a-f]{40}$`, c.image)
	msg := sprintf("%s/%s: образ %q должен иметь вид ghcr.io/alekasndr1/telemetry:<SHA коммита>", [input.kind, input.metadata.name, c.image])
}

deny contains msg if {
	some c in containers
	some section in ["requests", "limits"]
	some resource in ["cpu", "memory"]
	not c.resources[section][resource]
	msg := sprintf("%s/%s: контейнер %s без resources.%s.%s", [input.kind, input.metadata.name, c.name, section, resource])
}

deny contains msg if {
	workload
	not input.spec.template.spec.securityContext.runAsNonRoot
	msg := sprintf("%s/%s: не задано runAsNonRoot: true", [input.kind, input.metadata.name])
}

deny contains msg if {
	some c in containers
	not c.readinessProbe
	msg := sprintf("%s/%s: контейнер %s без readinessProbe", [input.kind, input.metadata.name, c.name])
}

deny contains msg if {
	workload
	input.spec.replicas != 3
	msg := sprintf("%s/%s: replicas = %v, по варианту требуется 3", [input.kind, input.metadata.name, input.spec.replicas])
}

deny contains msg if {
	some label in required_labels
	not input.metadata.labels[label]
	msg := sprintf("%s/%s: нет метки %s", [input.kind, input.metadata.name, label])
}

deny contains msg if {
	input.kind == "Service"
	some p in input.spec.ports
	p.port != 8086
	msg := sprintf("Service/%s: порт %v, по варианту требуется 8086", [input.metadata.name, p.port])
}
