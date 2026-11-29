# Правила для плана OpenTofu в формате JSON (tofu show -json).
package main

import rego.v1

required_labels := {"org.bstu.course", "org.bstu.variant", "org.bstu.slug"}

changes contains rc if some rc in input.resource_changes

# Удаление namespace уничтожает все объекты внутри него.
deny contains msg if {
	some rc in changes
	rc.type == "kubernetes_namespace"
	"delete" in rc.change.actions
	msg := sprintf("%s: план удаляет namespace", [rc.address])
}

deny contains msg if {
	some rc in changes
	rc.type in {"kubernetes_namespace", "kubernetes_config_map", "kubernetes_resource_quota"}
	rc.change.after != null
	some label in required_labels
	not rc.change.after.metadata[0].labels[label]
	msg := sprintf("%s: нет метки %s", [rc.address, label])
}

deny contains msg if {
	some rc in changes
	rc.type == "kubernetes_namespace"
	rc.change.after != null
	not startswith(rc.change.after.metadata[0].name, "gitops06")
	msg := sprintf("%s: namespace %q не относится к варианту", [rc.address, rc.change.after.metadata[0].name])
}

# Пакет без зафиксированной версии делает повторное развёртывание невоспроизводимым.
deny contains msg if {
	some rc in changes
	rc.type == "helm_release"
	rc.change.after != null
	object.get(rc.change.after, "version", "") == ""
	msg := sprintf("%s: не зафиксирована версия пакета", [rc.address])
}

deny contains msg if {
	some rc in changes
	rc.type == "kubernetes_config_map"
	rc.change.after != null
	some key, _ in rc.change.after.data
	regex.match(`(?i)(password|token|secret)`, key)
	msg := sprintf("%s: секрет %s в ConfigMap", [rc.address, key])
}
