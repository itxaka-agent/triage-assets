#!/bin/sh
set -e
cd /yip && go build -buildvcs=false -o /usr/local/bin/yip . 2>&1 | tail -3
echo "yip built from $(grep -m1 'yip' /yip/go.mod) at tag v1.27.1"
for ex in main pr-914; do
  for mode in active_mode passive_mode; do
    rm -rf /run/cos /etc/systemd/system/demo.service.d
    mkdir -p /run/cos && echo 1 > /run/cos/$mode
    yip -s initramfs /ex/$ex.yaml >/tmp/yip.log 2>&1 || true
    f=/etc/systemd/system/demo.service.d/override.conf
    if [ ! -f $f ]; then r="no override.conf written"
    elif grep -q '^FailureAction=reboot' $f; then r="FailureAction=reboot (reboots on failure)"
    else r="no FailureAction (no reboot)"; fi
    echo "example=$ex boot=$mode -> $r"
  done
done
echo "--- yip log, last run (pr-914, passive_mode):"; grep -i "if\|skip\|stage" /tmp/yip.log | head -20
