#!/usr/bin/env bash
# Боевой инцидент #02: «Магазин №205 — терминал не видит внешний IP 8.8.8.8»
set -e

for ns in store gw isp; do
  ip netns del "$ns" 2>/dev/null || true
done

# Топология: store (10.20.1.10/24) <-> gw (10.20.1.1/24 | 172.16.0.1/30) <-> isp (172.16.0.2/30, lo: 8.8.8.8/32)
ip netns add store
ip netns add gw
ip netns add isp

ip link add v-store type veth peer name v-gw-in
ip link add v-gw-out type veth peer name v-isp

ip link set v-store netns store
ip link set v-gw-in netns gw
ip link set v-gw-out netns gw
ip link set v-isp netns isp

ip netns exec store ip a add 10.20.1.10/24 dev v-store
ip netns exec gw ip a add 10.20.1.1/24 dev v-gw-in
ip netns exec gw ip a add 172.16.0.1/30 dev v-gw-out
ip netns exec isp ip a add 172.16.0.2/30 dev v-isp
ip netns exec isp ip a add 8.8.8.8/32 dev lo

ip netns exec store ip link set v-store up
ip netns exec gw ip link set v-gw-in up
ip netns exec gw ip link set v-gw-out up
ip netns exec isp ip link set lo up
ip netns exec isp ip link set v-isp up

# На gw форвардинг включен
ip netns exec gw sysctl -qw net.ipv4.ip_forward=1

# --- ЗАЛОЖЕННЫЕ ПОЛОМКИ ---
# 1) На store прописан неверный шлюз по умолчанию (10.20.1.254 вместо 10.20.1.1)
ip netns exec store ip r add default via 10.20.1.254
# 2) На gw НЕ настроен NAT (MASQUERADE) на исходящем интерфейсе v-gw-out
#    (а isp, как реальный интернет, не знает маршрута до серой сети 10.20.1.0/24)

echo "============================================================"
echo "ИНЦИДЕНТ #02 ЗАПУЩЕН!"
echo "Тикет из магазина №205: терминал (store, 10.20.1.10/24)"
echo "не может достучаться до внешнего адреса 8.8.8.8."
echo "Цель: починить, чтобы заработала команда:"
echo "  sudo ip netns exec store ping -c 2 8.8.8.8"
echo "============================================================"
