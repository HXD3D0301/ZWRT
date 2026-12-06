#!/bin/sh
# Seed .config for the CI build: F7005MV3 + the package set carried over from
# the previous Nokia XG-040G-MD build, plus the requested proxy/update tools.
set -e

DEVICE=zte_f7005mv3

cat > .config <<CONF
CONFIG_TARGET_zte=y
CONFIG_TARGET_zte_zx279133=y
CONFIG_TARGET_zte_zx279133_DEVICE_${DEVICE}=y
CONFIG_DEVEL=y
CONFIG_CCACHE=y

# eBPF packages (dae, mcfast) need BTF + BPF events in the kernel
CONFIG_KERNEL_DEBUG_INFO=y
# CONFIG_KERNEL_DEBUG_INFO_REDUCED is not set
CONFIG_KERNEL_DEBUG_INFO_BTF=y
CONFIG_KERNEL_DEBUG_INFO_BTF_MODULES=y
CONFIG_KERNEL_MODULE_ALLOW_BTF_MISMATCH=y
CONFIG_KERNEL_BPF_EVENTS=y
CONFIG_KERNEL_KPROBES=y

# explicit deps of dae so a missing symbol is visible
CONFIG_PACKAGE_kmod-sched-bpf=y
CONFIG_PACKAGE_kmod-xdp-sockets-diag=y
CONFIG_PACKAGE_kmod-veth=y

# --- generic tools from the 040gmd build ---
CONFIG_PACKAGE_smartdns=y
CONFIG_PACKAGE_luci-app-smartdns=y
CONFIG_PACKAGE_luci-i18n-smartdns-zh-cn=y
CONFIG_PACKAGE_lldpd=y
CONFIG_PACKAGE_ttyd=y
CONFIG_PACKAGE_vim=y
CONFIG_PACKAGE_tcpdump=y
CONFIG_PACKAGE_tc-full=y
CONFIG_PACKAGE_ip-full=y
CONFIG_PACKAGE_curl=y
CONFIG_PACKAGE_ca-bundle=y
CONFIG_PACKAGE_openssl-util=y
CONFIG_PACKAGE_kmod-sched-core=y
CONFIG_PACKAGE_kmod-sched-cake=y
CONFIG_PACKAGE_kmod-sched-ets=y
CONFIG_PACKAGE_kmod-sched-flower=y
CONFIG_PACKAGE_kmod-sched-act-police=y

# --- requested proxy / update tools ---
CONFIG_PACKAGE_luci-app-prism=y
CONFIG_PACKAGE_luci-app-flowproxy=y
CONFIG_PACKAGE_dae=y
CONFIG_PACKAGE_mcfast=y
CONFIG_PACKAGE_luci-app-fwupdate=y
CONFIG_PACKAGE_fwupdate=y
CONF

make defconfig

grep -q "^CONFIG_TARGET_zte_zx279133_DEVICE_${DEVICE}=y$" .config || {
	echo "ERROR: device symbol not selected" >&2
	grep -E '^CONFIG_TARGET_zte_zx279133_DEVICE_' .config | head
	exit 1
}

echo "== kernel bpf =="
grep -E '^CONFIG_KERNEL_(DEBUG_INFO_BTF|BPF_EVENTS|KPROBES)=' .config || true

missing=
for p in luci-app-prism luci-app-flowproxy dae mcfast luci-app-fwupdate fwupdate \
         smartdns lldpd ttyd vim tcpdump tc-full ip-full curl ca-bundle; do
	grep -q "^CONFIG_PACKAGE_${p}=y$" .config || missing="$missing $p"
done

[ -n "$missing" ] && echo "WARNING: not selected:$missing"

for p in luci-app-prism luci-app-flowproxy dae mcfast luci-app-fwupdate fwupdate; do
	grep -q "^CONFIG_PACKAGE_${p}=y$" .config || {
		echo "ERROR: required package $p not selected" >&2
		exit 1
	}
done

echo "== selected extras =="
grep -E '^CONFIG_PACKAGE_(luci-app-prism|luci-app-flowproxy|dae|mcfast|luci-app-fwupdate|fwupdate|smartdns|luci-app-smartdns|lldpd|ttyd|tcpdump|vim|tc-full|ip-full|curl|ca-bundle)=' .config | sort
