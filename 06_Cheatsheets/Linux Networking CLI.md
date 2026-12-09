---
tags:
  - cheatsheet
  - linux
  - cli
aliases:
  - Шпаргалка Linux CLI
created: 2026-12-01
---

# Linux Networking CLI — Шпаргалка

Быстрый справочник сетевых команд для диагностики (troubleshooting) и лабораторных в WSL2 Debian. Будет пополняться по мере прохождения тем.

---

## 1. Интерфейсы, IP-адреса и ARP (`iproute2`)

```bash
ip -br a                    # Кратко: интерфейсы, статус (UP/DOWN) и IP-адреса
ip -br link                 # Кратко: интерфейсы и MAC-адреса (L2)
ip a show dev eth0          # Подробно про конкретный интерфейс
ip r                        # Таблица маршрутизации (ip route)
ip r get 8.8.8.8            # Какой маршрут и исходящий IP выберет ядро до цели
sudo ip r add 10.200.1.0/24 via 10.10.1.1   # Добавить статический маршрут
sudo ip r add default via 10.10.1.1         # Добавить маршрут по умолчанию (0.0.0.0/0)
sudo ip r del 10.200.1.0/24                 # Удалить маршрут
sudo sysctl -w net.ipv4.ip_forward=1        # Включить маршрутизацию (форвардинг) в ядре Linux
ip neigh                    # Таблица ARP / NDP (соответствие IP ↔ MAC, статус REACHABLE/STALE/FAILED)
sudo ip neigh flush all     # Очистить ARP-кэш
```

## 2. Проверка связности и маршрута (L3)

```bash
ping -c 4 8.8.8.8           # 4 ICMP Echo-запроса
traceroute -n 8.8.8.8       # Трассировка маршрута без DNS-резолва (-n быстрее)
mtr -n -r -c 10 8.8.8.8     # Комбо ping + traceroute (видно потери на каждом хопе)
arping -I eth0 -c 3 <IP>    # Проверка доступности хоста на L2 в локальной подсети
```

## 3. Порты, сокеты и проверка сервисов (L4/L7)

```bash
ss -tulnp                   # Все слушающие TCP/UDP сокеты + процессы (требует sudo для PID)
ss -tan                     # Все TCP-соединения (включая ESTABLISHED, TIME-WAIT)
nc -zv <host> <port>        # Проверка доступности TCP-порта (RST = Connection refused, DROP = Timeout)
nc -lvnp <port>             # Поднять тестовый TCP-слушатель на порту (для проверки связи)
curl -I https://example.com # Проверить HTTP-заголовки ответа (метод HEAD)
```

## 4. DNS (L7)

```bash
cat /etc/resolv.conf        # Посмотреть системные DNS-серверы
dig ya.ru                   # Полный DNS-ответ (status: NOERROR/NXDOMAIN/SERVFAIL, ANSWER)
dig ya.ru +short            # Быстро получить только A-запись (IP)
dig @8.8.8.8 ya.ru          # Запрос к конкретному DNS-серверу (обходя /etc/resolv.conf)
dig ya.ru MX +short         # Запросить конкретный тип записи (MX, NS, AAAA, TXT)
dig -x 8.8.8.8 +short       # Обратный DNS-запрос (PTR: IP → домен)
dig +trace ya.ru            # Полная цепочка резолва от корневых серверов (.)
```

## 5. Захват трафика (`tcpdump`)

```bash
sudo tcpdump -i eth0 -nn                    # Весь трафик на eth0 без DNS/port-резолва
sudo tcpdump -i any -nn icmp                # Только ICMP (ping) на всех интерфейсах
sudo tcpdump -i eth0 -nn port 53            # Только DNS-трафик
sudo tcpdump -i eth0 -nn host 1.1.1.1 -w dump.pcap  # Сохранить дамп для Wireshark
```

## 6. Сетевые пространства имён (`ip netns`) и виртуальные кабели (`veth`)

```bash
sudo ip netns add <name>                    # Создать namespace
ip netns list                               # Список namespace'ов
sudo ip netns exec <name> <cmd>             # Выполнить команду внутри namespace
sudo ip netns del <name>                    # Удалить namespace

# Соединить два namespace виртуальным кабелем (veth-парой):
sudo ip link add veth1 type veth peer name veth2
sudo ip link set veth1 netns <ns1>
sudo ip link set veth2 netns <ns2>
sudo ip netns exec <ns1> ip addr add 10.10.1.10/24 dev veth1
sudo ip netns exec <ns1> ip link set veth1 up
```

## 7. NAT в Linux (`iptables`)

```bash
sudo iptables -t nat -A POSTROUTING -o <out_if> -j MASQUERADE  # Включить SNAT/PAT на исходящем интерфейсе
sudo iptables -t nat -L -n -v                                  # Посмотреть правила NAT и счётчики пакетов
```

---
*Связано с: [[00_Окружение WSL2 и сетевые пространства имен (ip netns)]], [[03_Протокол ARP и L2-адресация]], [[04_TCP 3-way handshake, флаги и сравнение с UDP]], [[08_Протокол DNS и диагностика через dig]], [[09_Статическая маршрутизация и таблица маршрутизации Linux]], [[10_NAT (SNAT, DNAT, PAT-Masquerade)]], [[00_Home]]*
