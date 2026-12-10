#!/usr/bin/env bash
set -euo pipefail
external_if=$(ip -4 route show default | awk 'NR==1 {print $5}')
test -n "$external_if"
for port in 22 80; do
  iptables -C INPUT -p tcp --dport "$port" -j ACCEPT 2>/dev/null || iptables -I INPUT 1 -p tcp --dport "$port" -j ACCEPT
done
iptables -N EXAMEN-FINAL 2>/dev/null || true
iptables -F EXAMEN-FINAL
iptables -A EXAMEN-FINAL -m conntrack --ctstate ESTABLISHED,RELATED -j RETURN
iptables -A EXAMEN-FINAL -i "$external_if" -p tcp -m conntrack --ctorigdstport 80 -j RETURN
iptables -A EXAMEN-FINAL -i "$external_if" -j DROP
iptables -A EXAMEN-FINAL -j RETURN
iptables -C DOCKER-USER -j EXAMEN-FINAL 2>/dev/null || iptables -I DOCKER-USER 1 -j EXAMEN-FINAL
