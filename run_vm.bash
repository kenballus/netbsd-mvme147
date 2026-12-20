#!/bin/bash

set -euo pipefail

IFNAME=''
if [ -z "$IFNAME" ]; then
    echo "Edit this script to set the IFNAME variable to the name of the ethernet interface connected to your 147."
    exit 1
fi
TAPNAME=macvtap0

run0 sh -euc "ip link set $IFNAME up
              ip link add link $IFNAME name $TAPNAME type macvtap mode bridge || true
              ip link set $TAPNAME up"

TAPDEV="/dev/tap$(cat "/sys/class/net/$TAPNAME/ifindex")"
run0 chown "$(whoami):$(whoami)" "$TAPDEV"

qemu-system-x86_64 \
    -nographic \
    -enable-kvm \
    -cpu host \
    -m 1G \
    -smp 2 \
    -drive file=./anita-workdir/wd0.img,format=raw \
    -netdev tap,id=n0,fd=3 \
    -device virtio-net-pci,netdev=n0,mac="$(cat "/sys/class/net/$TAPNAME/address")" \
    3<>"$TAPDEV"
