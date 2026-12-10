#!/bin/bash

set -euo pipefail

if [ ! -d ./anita ]; then
    git clone https://github.com/gson1703/anita
fi

NETBSD_VERSION='11.1'
HOSTARCH='amd64'

rm -f ./anita-workdir/wd0.img

python3 ./anita/anita --workdir ./anita-workdir \
                      --disk-size 8G \
                      --memory-size 1G \
                      --sets base,etc,kern-GENERIC \
                      --image-format=sparse \
                      --vmm-args='-enable-kvm -cpu host -smp 2' \
                      install "https://cdn.netbsd.org/pub/NetBSD/NetBSD-$NETBSD_VERSION/$HOSTARCH/"

python3 -m http.server 8000 --bind 127.0.0.1 &
HTTPD_PID="$!"
trap 'kill "$HTTPD_PID"' EXIT

python3 ./anita/anita --workdir ./anita-workdir \
                      --memory-size 1G \
                      --image-format=sparse \
                      --vmm-args='-enable-kvm -cpu host -smp 2' \
                      --persist \
                      --run 'sh -euc "dhcpcd -w &&
                                      ftp -o /tmp/vm_setup.sh http://10.0.2.2:8000/vm_setup.sh &&
                                      sh /tmp/vm_setup.sh"' \
                      boot "https://cdn.netbsd.org/pub/NetBSD/NetBSD-$NETBSD_VERSION/$HOSTARCH/"
