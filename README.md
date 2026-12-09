# Network Infrastructure & Troubleshooting Labs

Портфолио практических лабораторных стендов, скриптов эмуляции сетевых инцидентов и Runbook-инструкций по поддержке сетевой инфраструктуры (**Linux Networking + Cisco IOS + Wireshark**).

**Автор:** Корняков Савва (студент 3-го курса, 09.03.01 «Информатика и вычислительная техника», РОСНОУ)

---

## Содержание репозитория

### 1. Лабораторные стенды (`02_Labs/`)
- **`lab01_http.pcap`** — захват живого HTTP-трафика (`tcpdump` в Linux) с разбором инкапсуляции по уровням OSI (L2 Ethernet II, L3 IPv4/TTL, L4 TCP 3-way handshake, L7 HTTP) в Wireshark.
- **`lab02_vlan_basic.pkt`** *(Cisco Packet Tracer)* — сегментация типовой сети магазина на **Cisco 2960 + 2911**:
  - разделение на изолированные сегменты **VLAN 10 (Кассы)** и **VLAN 20 (Камеры)**;
  - настройка Access/Trunk (802.1Q) и межвлановой маршрутизации **Router-on-a-Stick**;
  - настройка DHCP-сервера на маршрутизаторе с пулами под каждый VLAN.
- **`lab02_ospf.pkt`** *(Cisco Packet Tracer)* — динамическая маршрутизация **OSPF (Area 0)** между двумя маршрутизаторами Cisco 2911 (соседство `FULL`, обмен маршрутами, проверка `show ip ospf neighbor` / `show ip route ospf`).

### 2. Runbook для 1-й линии поддержки (`03_Runbooks/`)
- [**Runbook #01: Касса в магазине потеряла связь с сервисом ЦОД**](03_Runbooks/Runbook_01_Нет_связи_кассы_с_ЦОД.md) — пошаговый чек-лист первичной диагностики по уровням OSI (**L1 → L7**: физика/DHCP/APIPA → шлюз/ARP → маршрутизация → DNS `dig` → TCP-порт `nc -zv`) с критериями эскалации на 2-ю линию.

### 3. Эмуляция сетевых инцидентов в Linux (`04_Incidents/`)
- [**`incident01_setup.sh`**](04_Incidents/incident01_setup.sh) — Bash-скрипт для развёртывания изолированной топологии **«Касса ↔ Роутер ↔ ЦОД»** на базе **Linux Network Namespaces (`ip netns`, `veth`)** с заложенными сбоями на L3 (`net.ipv4.ip_forward`) и L4 (`iptables DROP`) для отработки live-troubleshooting.

### 4. Автоматизация диагностики (`07_Scripts/`)
- [**`netcheck.py`**](07_Scripts/netcheck.py) — Python-утилита для автоматической пошаговой диагностики сети по уровням OSI (**L1 → L3 → L7 DNS → L4 TCP**) без внешних зависимостей (`python3 netcheck.py <host> [port]`).

### 5. Технические шпаргалки (`06_Cheatsheets/`)
- [**Linux Networking CLI**](06_Cheatsheets/Linux%20Networking%20CLI.md) — `ip`, `ss`, `ping`, `arping`, `mtr`, `dig`, `nc`, `tcpdump`, `iptables` (NAT), `ip netns`.
- [**Cisco IOS CLI**](06_Cheatsheets/Cisco%20IOS%20CLI.md) — VLAN, Access/Trunk, Router-on-a-Stick, DHCP/Relay, Static Routing, OSPF, NAT.

---

## Стек технологий
`Linux (Debian / WSL2)` · `iproute2` · `ip netns` · `iptables` · `tcpdump` · `Wireshark` · `Cisco IOS` · `Cisco Packet Tracer` · `OSI / TCP-IP` · `VLAN 802.1Q` · `DHCP` · `DNS` · `OSPF` · `NAT` · `Markdown`
