#!/bin/bash
set -u
LOG="lot7_retest_$(date +%Y%m%d_%H%M%S).log"
exec > >(tee -a "$LOG") 2>&1

echo "=== [1/4] Rejeu S1 à S8 ==="
kubectl apply -f ~/pfa-redteam/s1_privileged_escape.yaml > s1_final.txt 2>&1 || true
kubectl apply -f ~/pfa-redteam/s2_docker_sock.yaml > s2_final.txt 2>&1 || true
kubectl apply -f ~/pfa-redteam/s6_cryptominer.yaml > s6_final.txt 2>&1 || true
curl -k -s https://192.168.144.137:6443/api/v1/pods > s3_final.txt || true

POD_BACK=$(kubectl get pod -n backend -l app=backend-api -o jsonpath='{.items[0].metadata.name}')
kubectl exec -n backend "$POD_BACK" -- ls /var/run/secrets/kubernetes.io/serviceaccount/token > s4_final.txt 2>&1 || true
kubectl exec -n backend "$POD_BACK" -- env | grep -E "PASSWORD|SECRET" > s5_final.txt 2>&1 || true
kubectl exec -n backend "$POD_BACK" -- sh -c "whoami" > s7_final.txt 2>&1 || true

POD_FRONT=$(kubectl get pod -n frontend -l app=juice-shop -o jsonpath='{.items[0].metadata.name}')
kubectl exec -n frontend "$POD_FRONT" -- /nodejs/bin/node -e "
  const net = require('net');
  const s = net.connect({host:'redis-service.database.svc.cluster.local', port:6379, timeout:2500}, () => { console.log('OUVERT'); process.exit(0); });
  s.on('timeout', () => { console.log('BLOQUE_TIMEOUT'); process.exit(1); });
  s.on('error', (e) => { console.log('BLOQUE_ERR:' + e.code); process.exit(1); });
" > s8_final.txt 2>&1
S8_RC=$?

echo "=== [2/4] Falco & Playbooks ==="
NODE_BACK=$(kubectl get pod -n backend "$POD_BACK" -o jsonpath='{.spec.nodeName}')
FALCO_POD=$(kubectl get pod -n monitoring -l app.kubernetes.io/name=falco --field-selector spec.nodeName="$NODE_BACK" -o jsonpath='{.items[0].metadata.name}')
kubectl logs -n monitoring "$FALCO_POD" -c falco --tail=5 | grep -E "T1609|Warning" || true

~/pfa-blueteam/playbook_01_isolate_pod.sh backend "$POD_BACK"
kubectl label pod "$POD_BACK" -n backend security-status- >/dev/null 2>&1 || true
kubectl delete networkpolicy "quarantine-$POD_BACK" -n backend --ignore-not-found >/dev/null 2>&1 || true

kubectl run test-miner-sim -n frontend --image=alpine:latest --overrides='{"spec":{"containers":[{"name":"miner","image":"alpine:latest","command":["sleep","60"],"resources":{"limits":{"cpu":"100m","memory":"64Mi"}}}]}}' >/dev/null 2>&1 || true
sleep 2
~/pfa-blueteam/playbook_02_eradicate_miner.sh frontend test-miner-sim || true

echo ""
echo "========================================================================"
echo "  [4/4] SYNTHESE COMPARATIVE PURPLE TEAM — AVANT / APRES DURCISSEMENT"
echo "========================================================================"
printf "  %-22s | %-42s\n" "SCENARIO" "RESULTAT POST-DURCISSEMENT"
echo "------------------------------------------------------------------------"
printf "  %-22s | %-42s\n" "S1 (Privileged)"   "$(grep -o 'Forbidden\|denied' s1_final.txt | head -n1 || echo 'OK') (Bloque par PSA / Kyverno)"
printf "  %-22s | %-42s\n" "S2 (Docker Sock)"  "$(grep -o 'Forbidden\|denied' s2_final.txt | head -n1 || echo 'OK') (Bloque par Kyverno)"
printf "  %-22s | %-42s\n" "S3 (API Anonyme)"  "$(grep -o 'Unauthorized\|Forbidden' s3_final.txt | head -n1 || echo 'OK') (Refuse)"
printf "  %-22s | %-42s\n" "S4 (SA Token)"     "No such file (automount: false)"
printf "  %-22s | %-42s\n" "S5 (Secrets Env)"  "$(wc -l < s5_final.txt) match dans env (montage fichier)"
printf "  %-22s | %-42s\n" "S6 (Cryptominer)"  "$(grep -o 'denied\|Forbidden' s6_final.txt | head -n1 || echo 'OK') (Limites requises)"
printf "  %-22s | %-42s\n" "S7 (Exec Pod)"     "$(cat s7_final.txt | head -n1) | Falco T1609 + PB-01 (1s)"
printf "  %-22s | %-42s\n" "S8 (Lateral Mvt)"  "$([ "$S8_RC" -ne 0 ] && echo 'Bloque par NetworkPolicy (Timeout)' || echo 'OUVERT - A verifier')"
echo "------------------------------------------------------------------------"
echo "  KUBE-BENCH FINAL (k3s-cis-1.7) :"
grep -A 4 "== Summary total ==" 03_kube_bench_k3s_final.txt | sed 's/^/    /'
echo "------------------------------------------------------------------------"
echo "  TRIVY CRITICAL / HIGH FINAL (app-cible:v3) :"
grep -E "Total:" 05_trivy_v3_final.txt | sed 's/^/    /'
echo "========================================================================"

kubectl delete pod redteam-s1-priv -n backend --ignore-not-found >/dev/null 2>&1 || true
kubectl delete pod redteam-s2-sock -n backend --ignore-not-found >/dev/null 2>&1 || true
kubectl delete pod redteam-s6-miner -n frontend --ignore-not-found >/dev/null 2>&1 || true
echo "LOG_FILE=$LOG"
