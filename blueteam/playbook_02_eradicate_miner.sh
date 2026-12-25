#!/bin/bash
NS=$1
POD=$2
START=$(date +%s)
echo "[PLAYBOOK-02] Détection cryptomining/processus illicite sur $POD ($NS)..."

kubectl describe pod "$POD" -n "$NS" > "/tmp/incident_${NS}_${POD}.txt"
kubectl delete pod "$POD" -n "$NS" --grace-period=0 --force

END=$(date +%s)
echo "[PLAYBOOK-02] Pod éradiqué en $((END - START)) secondes."
