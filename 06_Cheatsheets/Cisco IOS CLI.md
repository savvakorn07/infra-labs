---
tags:
  - cheatsheet
  - cisco
  - ios
  - cli
aliases:
  - Шпаргалка Cisco IOS
created: 2026-12-08
---

# Cisco IOS CLI — Шпаргалка

Быстрый справочник команд для коммутаторов и маршрутизаторов Cisco (Packet Tracer и реальное оборудование). Будет пополняться по мере прохождения тем.

---

## 1. Режимы работы и базовые команды

```ios
enable                          ! Переход в привилегированный режим (#)
configure terminal              ! Режим глобальной конфигурации (config)#
end  (или Ctrl+Z)               ! Выйти сразу в привилегированный режим (#)
exit                            ! Выйти на один уровень назад
do <команда>                    ! Выполнить show-команду прямо из режима (config)#
write memory  (или copy run start) ! Сохранить конфигурацию в NVRAM
```

## 2. Коммутация L2, VLAN и STP (Switch)

```ios
! Создание VLAN
vlan 10
 name KASSY
exit

! Настройка Access-порта (для конечного устройства: касса, ПК, камера)
interface FastEthernet0/1
 switchport mode access
 switchport access vlan 10
 spanning-tree portfast          ! Мгновенный переход в FWD (для DHCP/касс)
 spanning-tree bpduguard enable  ! Защита от чужих свитчей/петель (err-disabled)
 no shutdown
exit

! Сделать свитч Root Bridge и включить быстрый RSTP
spanning-tree mode rapid-pvst
spanning-tree vlan 10 priority 4096
```

! Настройка диапазона портов сразу
interface range FastEthernet0/1 - 2
 switchport mode access
 switchport access vlan 10
exit

! Настройка Trunk-порта (между свитчами или к роутеру)
interface GigabitEthernet0/1
 switchport mode trunk
 switchport trunk allowed vlan 10,20
 no shutdown
exit
```

## 3. Router-on-a-Stick (Сабинтерфейсы на роутере)

```ios
interface GigabitEthernet0/0
 no shutdown
exit

interface GigabitEthernet0/0.10
 encapsulation dot1Q 10
 ip address 10.10.10.1 255.255.255.0
exit

interface GigabitEthernet0/0.20
 encapsulation dot1Q 20
 ip address 10.10.20.1 255.255.255.0
exit
```

## 4. DHCP-сервер и DHCP Relay (на роутере)

```ios
! Исключить статические адреса (шлюз, серверы)
ip dhcp excluded-address 10.10.10.1 10.10.10.10

! Создать DHCP-пул
ip dhcp pool KASSY_POOL
 network 10.10.10.0 255.255.255.0
 default-router 10.10.10.1
 dns-server 8.8.8.8
exit

! DHCP Relay (если DHCP-сервер в другой подсети)
interface GigabitEthernet0/0.10
 ip helper-address 10.200.1.10
exit
```

## 5. Статическая маршрутизация (на роутере)

```ios
! Статический маршрут к конкретной подсети
ip route 10.200.1.0 255.255.255.0 10.10.1.1

! Маршрут по умолчанию (Default Route — 0.0.0.0/0)
ip route 0.0.0.0 0.0.0.0 10.10.1.1

! Удалить маршрут
no ip route 10.200.1.0 255.255.255.0 10.10.1.1
```

## 6. Динамическая маршрутизация OSPF (на роутере)

```ios
router ospf 1
 router-id 1.1.1.1
 network 10.10.1.0 0.0.0.255 area 0
 network 10.0.0.0 0.0.0.3 area 0
exit

show ip ospf neighbor           ! Соседи OSPF (должен быть статус FULL)
show ip route ospf              ! Маршруты, выученные по OSPF (буква O)
```

## 7. NAT / PAT (на роутере)

```ios
interface GigabitEthernet0/0
 ip nat inside
interface GigabitEthernet0/1
 ip nat outside
access-list 1 permit 10.10.1.0 0.0.0.255
ip nat inside source list 1 interface GigabitEthernet0/1 overload
show ip nat translations        ! Таблица активных NAT-трансляций
```

## 7. Диагностика L2/L3 (`show`-команды)

```ios
show vlan brief                 ! Список VLAN и какие порты в них назначены
show spanning-tree              ! Состояние STP: кто Root Bridge, роли портов (FWD / BLK)
show interfaces trunk           ! Список Trunk-портов, Native VLAN и разрешённые VLAN
show mac address-table          ! Таблица MAC-адресов (CAM-таблица)
show interfaces status          ! Статус всех портов (connected/notconnect, VLAN, скорость)
show ip interface brief         ! Список интерфейсов/сабинтерфейсов, IP и статус (up/up)
show ip route                   ! Таблица маршрутизации (C=Connected, S=Static, S*=Default)
show ip dhcp binding            ! Список выданных по DHCP IP-адресов и MAC-адресов клиентов
show running-config             ! Текущая активная конфигурация
```

---
*Связано с: [[05_Коммутация L2, таблица MAC и VLAN 802.1Q]], [[06_Access и Trunk порты, Router-on-a-Stick]], [[07_Протокол DHCP (DORA) и DHCP Relay]], [[Linux Networking CLI]], [[00_Home]]*
