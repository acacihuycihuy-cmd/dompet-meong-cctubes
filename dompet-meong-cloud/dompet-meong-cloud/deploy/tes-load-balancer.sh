#!/usr/bin/env bash
# Bukti load balancer dari terminal (laptop / Azure Cloud Shell).
# Pakai:  bash deploy/tes-load-balancer.sh 20.xx.xx.xx 20
LB="${1:?Isi IP publik load balancer, contoh: bash tes-load-balancer.sh 20.1.2.3}"
N="${2:-20}"
echo "Mengirim $N permintaan ke http://$LB/server-info.json"
for i in $(seq 1 "$N"); do
  curl -s --max-time 5 -H 'Connection: close' "http://$LB/server-info.json?n=$i" \
    | grep -o '"vm": *"[^"]*"\|"private_ip": *"[^"]*"' | tr '\n' ' '
  echo
done | tee /tmp/lb-hasil.txt
echo "---- Rekap ----"
grep -o '"vm": *"[^"]*"' /tmp/lb-hasil.txt | sort | uniq -c
