#!/bin/bash
NS=$1
POD=$2
START=$(date +%s)
echo "[PLAYBOOK-01] Alerte reçue pour le pod $POD dans $NS. Début du confinement..."

kubectl label pod "$POD" -n "$NS" security-status=quarantined --overwrite

cat << YAML | kubectl apply -f -
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: quarantine-$POD
  namespace: $NS
spec:
  podSelector:
    matchLabels:
      security-status: quarantined
  policyTypes: ["Ingress", "Egress"]
YAML

kubectl logs "$POD" -n "$NS" > "/tmp/forensic_${NS}_${POD}.log"
END=$(date +%s)
echo "[PLAYBOOK-01] Pod $POD isolé en $((END - START)) secondes (Cible KPI < 1800s)."
