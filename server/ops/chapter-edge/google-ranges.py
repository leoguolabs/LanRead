#!/usr/bin/python3
"""Keep the last known good Google common crawler ranges on fetch or reload failure."""
import ipaddress
import json
import os
from pathlib import Path
import subprocess
import tempfile
import urllib.request

URL = "https://developers.google.com/static/crawling/ipranges/common-crawlers.json"
TARGET = Path("/etc/nginx/lanread-google.geo")


def replace(data):
    with tempfile.NamedTemporaryFile(dir=TARGET.parent, delete=False) as tmp:
        tmp.write(data)
    os.replace(tmp.name, TARGET)


def main():
    with urllib.request.urlopen(URL, timeout=20) as response:
        document = json.load(response)
    networks = set()
    for entry in document["prefixes"]:
        network = ipaddress.ip_network(entry.get("ipv4Prefix") or entry["ipv6Prefix"])
        if not network.is_global or network.prefixlen < (16 if network.version == 4 else 32):
            raise ValueError(f"Unexpected Google network {network}")
        networks.add(str(network))
    if len(networks) < 50 or not all(any(ipaddress.ip_network(n).version == v for n in networks) for v in (4, 6)):
        raise ValueError("Incomplete Google crawler list")
    data = "".join(f"{network} 1;\n" for network in sorted(networks)).encode()
    previous = TARGET.read_bytes() if TARGET.exists() else None
    print(document["creationTime"], len(networks), "networks")
    if previous == data:
        return
    replace(data)
    try:
        subprocess.run(["/usr/sbin/nginx", "-t"], check=True)
        if subprocess.run(["systemctl", "is-active", "--quiet", "nginx"]).returncode == 0:
            subprocess.run(["systemctl", "reload", "nginx"], check=True)
    except Exception:
        if previous is None:
            TARGET.unlink()
        else:
            replace(previous)
        raise


if __name__ == "__main__":
    main()
