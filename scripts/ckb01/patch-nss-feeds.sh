#!/usr/bin/env bash
set -euo pipefail

# Idempotently enable QCA NSS ECM RAWIP (ARPHRD_RAWIP / rmnet_nss) support
# in the nss_packages feed when kmod-rmnet-nss is selected (not only when
# Quectel's out-of-tree kmod-qmi_wwan_q is selected).

ECM_MK="${1:-feeds/nss_packages/qca-nss-ecm/Makefile}"

if [ ! -f "$ECM_MK" ]; then
  echo "ERROR: $ECM_MK not found; run './scripts/feeds update -a' first" >&2
  exit 1
fi

python3 - "$ECM_MK" <<'PY'
from pathlib import Path
import sys

p = Path(sys.argv[1])
text = p.read_text()
orig = text

old_rawip = "ifneq ($(CONFIG_PACKAGE_kmod-qmi_wwan_q),)\nECM_MAKE_OPTS+=ECM_INTERFACE_RAWIP_ENABLE=y\nendif"
new_rawip = "ifneq ($(CONFIG_PACKAGE_kmod-qmi_wwan_q)$(CONFIG_PACKAGE_kmod-rmnet-nss),)\nECM_MAKE_OPTS+=ECM_INTERFACE_RAWIP_ENABLE=y\nendif"

if new_rawip in text:
    print("qca-nss-ecm Makefile already patched for kmod-rmnet-nss RAWIP")
elif old_rawip in text:
    text = text.replace(old_rawip, new_rawip, 1)
    print("Enabled ECM_INTERFACE_RAWIP_ENABLE for kmod-rmnet-nss")
else:
    raise SystemExit(f"ERROR: expected RAWIP stanza not found in {p}")

if "\tCONFIG_PACKAGE_kmod-rmnet-nss" not in text:
    marker = "CONFIG_NSS_DRV_PPPOE_ENABLE"
    if marker in text:
        text = text.replace(marker, marker + " \\\n\tCONFIG_PACKAGE_kmod-rmnet-nss", 1)
        print("Added CONFIG_PACKAGE_kmod-rmnet-nss to qca-nss-ecm PKG_CONFIG_DEPENDS")

if text != orig:
    p.write_text(text)
PY
