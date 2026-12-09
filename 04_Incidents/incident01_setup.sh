#!/usr/bin/env bash
# Боевой инцидент #01: «Магазин №142 — касса не может подключиться к сервису ЦОД (10.200.1.50:8080)»
set -e

# Очистка старых namespace, если остались
for ns in kassa router dc; do
  ip netns del "$ns" 2>/dev/null || true
done

# Создание топологии: kassa (10.10.1.10/24) <-> router (10.10.1.1/24 | 10.200.1.1/24) <-> dc (10.200.1.50/24)
ip netns add kassa
ip netns add router
ip netns add dc

ip link add v-kassa type veth peer name v-rk
ip link add v-rd type veth peer name v-dc

ip link set v-kassa netns kassa
ip link set v-rk netns router
ip link set v-rd netns router
ip link set v-dc netns dc

ip netns exec kassa ip a add 10.10.1.10/24 dev v-kassa
ip netns exec router ip a add 10.10.1.1/24 dev v-rk
ip netns exec router ip a add 10.200.1.1/24 dev v-rd
ip netns exec dc ip a add 10.200.1.50/24 dev v-dc

ip netns exec kassa ip link set v-kassa up
ip netns exec router ip link set v-rk up
ip netns exec router ip link set v-rd up
ip netns exec dc ip link set v-dc up

# Настройка маршрутов (на kassa и dc маршруты ЕСТЬ!)
ip netns exec kassa ip r add default via 10.10.1.1
ip netns exec dc ip r add 10.10.1.0/24 via 10.200.1.1

# --- ЗАЛОЖЕННЫЕ ПОЛОМКИ ---
# 1) На router выключен ip_forward
ip netns exec router sysctl -qw net.ipv4.ip_forward=0
# 2) На dc фаервол дропает входящий TCP/8080
ip netns exec dc iptables -A INPUT -p tcp --dport 8080 -j DROP
# 3) Поднимаем сервис в ЦОД на порту 8080 в фоне (на 15 минут)
ip netns exec dc bash -c 'while true; do nc -lvnp 8080 >/dev/null 2>&1; done' &

echo "============================================================"
echo "ИНЦИДЕНТ #01 ЗАПУЩЕН!"
echo "Жалоба из магазина №142: касса (kassa, 10.10.1.10) не может"
echo "подключиться к сервису ЦОД (dc, 10.200.1.50) на TCP порт 8080."
echo "Цель: починить, чтобы заработала команда:"
echo "  sudo ip netns exec kassa nc -zv 10.200.1.50 8080"
echo "============================================================"
