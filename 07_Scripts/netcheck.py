#!/usr/bin/env python3
"""
netcheck.py — Автоматическая диагностика сетевой связности по уровням OSI (L1 → L7).
Использование:
    python3 netcheck.py <host_or_ip> [port]
Пример:
    python3 netcheck.py example.com 80
    sudo ip netns exec pos python3 netcheck.py 10.99.1.100 9000
"""

import errno
import ipaddress
import re
import socket
import subprocess
import sys


def run_cmd(cmd: list[str]) -> tuple[int, str]:
    """Запускает системную команду и возвращает (код_возврата, stdout+stderr)."""
    try:
        res = subprocess.run(cmd, capture_output=True, text=True, timeout=5)
        return res.returncode, (res.stdout + res.stderr).strip()
    except FileNotFoundError:
        return 127, f"Команда не найдена: {cmd[0]}"
    except subprocess.TimeoutExpired:
        return 124, "Таймаут выполнения команды"


def is_ipv4(value: str) -> bool:
    try:
        ipaddress.IPv4Address(value)
        return True
    except ValueError:
        return False


def check_l1() -> bool:
    print("\n[L1] Проверка физических/виртуальных интерфейсов (ip -br link)...")
    rc, out = run_cmd(["ip", "-br", "link"])
    if rc != 0:
        print(f"  [FAIL] Не удалось получить интерфейсы: {out}")
        return False

    up_ifaces = []
    for line in out.splitlines():
        parts = line.split()
        if len(parts) >= 2 and parts[0] != "lo" and parts[1] == "UP":
            up_ifaces.append(parts[0])

    if not up_ifaces:
        print("  [FAIL] Нет активных интерфейсов в состоянии UP (проверь кабель / ip link set <dev> up).")
        return False

    print(f"  [OK] Активные интерфейсы: {', '.join(up_ifaces)}")
    return True


def check_l3_gateway() -> bool:
    print("\n[L3] Проверка IP-адресов и шлюза по умолчанию...")
    _, addr_out = run_cmd(["ip", "-br", "a"])
    if "169.254." in addr_out:
        print("  [WARN] Обнаружен адрес APIPA (169.254.x.x) — проблема с получением IP по DHCP!")

    rc, route_out = run_cmd(["ip", "r"])
    if rc != 0 or not route_out:
        print("  [FAIL] Таблица маршрутизации пуста.")
        return False

    match = re.search(r"default via (\d+\.\d+\.\d+\.\d+)", route_out)
    if not match:
        print("  [WARN] Маршрут по умолчанию (default via ...) не найден.")
        return True

    gw = match.group(1)
    ping_rc, _ = run_cmd(["ping", "-c", "1", "-W", "1", gw])
    if ping_rc == 0:
        print(f"  [OK] Шлюз {gw} доступен (ping OK).")
        return True
    print(f"  [FAIL] Шлюз {gw} не отвечает на ping (проверь VLAN, маску или ARP).")
    return False


def check_l7_dns(target: str) -> str | None:
    if is_ipv4(target):
        return target

    print(f"\n[L7] Проверка DNS-разрешения для '{target}'...")
    try:
        resolved_ip = socket.gethostbyname(target)
        print(f"  [OK] Системный DNS разрешил {target} -> {resolved_ip}")
        return resolved_ip
    except socket.gaierror:
        print(f"  [FAIL] Системный DNS не смог разрешить '{target}'.")
        rc, ext_out = run_cmd(["dig", "@8.8.8.8", target, "+short"])
        if rc == 0 and ext_out:
            first_ip = ext_out.splitlines()[0].strip()
            print(f"  [INFO] Внешний DNS (8.8.8.8) ответил: {first_ip} -> сломан локальный DNS (/etc/resolv.conf)!")
        else:
            print("  [INFO] Внешний DNS (8.8.8.8) тоже не ответил -> нет сети или неверное имя домена.")
        return None


def check_l3_target(target_ip: str) -> bool:
    print(f"\n[L3] Проверка связности до цели {target_ip} (ping)...")
    rc, _ = run_cmd(["ping", "-c", "2", "-W", "1", target_ip])
    if rc == 0:
        print(f"  [OK] Узел {target_ip} отвечает на ping (маршрутизация в обе стороны работает).")
        return True
    print(f"  [WARN] {target_ip} не отвечает на ping (нет маршрута, NAT или ICMP закрыт фаерволом).")
    return False


def check_local_sockets(port: int) -> None:
    rc, out = run_cmd(["ss", "-tulnp"])
    if rc != 0 or not out:
        return
    matches = [line for line in out.splitlines() if f":{port} " in line or line.endswith(f":{port}")]
    if matches:
        print(f"  [INFO] Локальные сокеты на порту {port} (ss -tulnp):")
        for line in matches:
            print(f"    {line}")
    else:
        print(f"  [INFO] Локально на порту {port} ни один процесс не слушает (ss -tulnp).")


def check_l4_port(target_ip: str, port: int) -> bool:
    print(f"\n[L4] Проверка TCP-порта {target_ip}:{port}...")
    sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    sock.settimeout(2.0)
    try:
        err = sock.connect_ex((target_ip, port))
        if err == 0:
            print(f"  [OK] Порт {port} ОТКРЫТ (3-way handshake успешен)!")
            return True
        if err == errno.ECONNREFUSED:
            print(f"  [FAIL] Connection refused (прилетел TCP RST) -> служба на порту {port} не слушает или слушает только 127.0.0.1.")
            check_local_sockets(port)
            return False
        print(f"  [FAIL] Ошибка подключения (код {err}: {errno.errorcode.get(err, 'UNKNOWN')}).")
        return False
    except socket.timeout:
        print(f"  [FAIL] Connection timed out -> фаервол молча дропает пакеты (DROP) или нет обратного маршрута.")
        return False
    finally:
        sock.close()


def main() -> None:
    if len(sys.argv) < 2:
        print("Использование: python3 netcheck.py <host_or_ip> [port]")
        sys.exit(1)

    target = sys.argv[1]
    port = int(sys.argv[2]) if len(sys.argv) >= 3 else None

    print(f"=== Диагностика сети до {target}" + (f":{port}" if port else "") + " ===")
    if not check_l1():
        sys.exit(1)

    check_l3_gateway()
    target_ip = check_l7_dns(target)
    if not target_ip:
        sys.exit(1)

    check_l3_target(target_ip)
    if port is not None:
        check_l4_port(target_ip, port)

    print("\n=== Диагностика завершена ===")


if __name__ == "__main__":
    main()
