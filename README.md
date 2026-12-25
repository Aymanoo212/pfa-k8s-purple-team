# PFA — Sécurisation Kubernetes (Approche Red Team / Blue Team / Purple Team)

Dépôt de consolidation du projet sur cluster K3s (`master`, `ubuntu-worker-138`, `ubuntu-worker-139`) :
- `app-cible/` : application cible et `Dockerfile`
- `k8s-hardening/` : politiques Kyverno, Network Policies, RBAC, manifestes et clé publique Cosign (`cosign.pub`)
- `blueteam/` : règles Falco personnalisées et playbooks `PB-01` / `PB-02`
- `.github/workflows/devsecops-ci.yml` : pipeline CI (Hadolint, Gitleaks, build Docker, scan Trivy)

Note : la supervision tourne via Prometheus/Grafana (`Node Exporter Full` et `PFA Purple Team - Supervision Cluster`) ; l'ingestion SIEM externe (Wazuh) reste en perspective.
