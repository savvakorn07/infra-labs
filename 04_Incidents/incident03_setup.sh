#!/usr/bin/env bash
# Боевой инцидент #03: «Магазин №318 — касса не может подключиться к сервису лояльности (10.99.1.100:9000)»
set -e

for ns in pos fw app; do
  ip netns del "$ns" 2>/dev/null || true
done

# Топология: pos (10.30.1.10/24) <-> fw (10.30.1.1/24 | 10.99.1.1/24) <-> app (10.99.1.100/24)
ip netns add pos
ip netns add fw
ip netns add app

ip link add v-pos type veth peer name v-fw-in
ip link add v-fw-out type veth peer name v-app

ip link set v-pos netns pos
ip link set v-fw-in netns fw
ip link set v-fw-out netns fw
ip link set v-app netns app

ip netns exec pos ip a add 10.30.1.10/24 dev v-pos
ip netns exec fw ip a add 10.30.1.1/24 dev v-fw-in
ip netns exec fw ip a add 10.99.1.1/24 dev v-fw-out
ip netns exec app ip a add 10.99.1.100/24 dev v-app

ip netns exec fw ip link set v-fw-in up
ip netns exec fw ip link set v-fw-out up
ip netns exec app ip link set lo up
ip netns exec app ip link set v-app up

ip netns exec fw sysctl -qw net.ipv4.ip_forward=1
ip netns exec pos ip r add default via 10.30.1.1 2>/dev/null || true

# --- ЗАЛОЖЕННЫЕ ПОЛОМКИ ---
# 1) На pos интерфейс v-pos оставлен в состоянии DOWN (и из-за этого маршрут тоже не применился)
# 2) На app отсутствует обратный маршрут к 10.30.1.0/24 via 10.99.1.1
# 3) Сервис на app запущен, но слушает только localhost (127.0.0.1:9000) вместо 0.0.0.0:9000
ip netns exec app bash -c 'while true; do nc -l 127.0.0.1 9000 >/dev/null 2>&1; done' &

echo "============================================================"
echo "ИНЦИДЕНТ #03 ЗАПУЩЕН!"
echo "Тикет из магазина №318: касса (pos, 10.30.1.10/24) не может"
echo "подключиться к серверу лояльности (app, 10.99.1.100:9000)."
echo "Цель: починить, чтобы заработала команда:"
echo "  sudo ip netns exec pos nc -zv -w 2 10.99.1.100 9000"
echo "============================================================"
