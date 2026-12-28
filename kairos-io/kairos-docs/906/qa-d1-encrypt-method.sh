# ENCRYPT_METHOD command as built by kairos v4.9.3 kairos-init/pkg/stages/steps_cis_hardening.go:249-259 (set-if-unset)
apply() { cur=$(awk '/^[[:space:]]*ENCRYPT_METHOD[[:space:]]/{print $2; exit}' /etc/login.defs); if [ -n "$cur" ]; then :; elif [ -n "$cur" ]; then sed -i -E 's|^([[:space:]]*)ENCRYPT_METHOD[[:space:]]+.*$|\1ENCRYPT_METHOD\tSHA512|' /etc/login.defs; else [ -n "$(tail -c1 /etc/login.defs)" ] && printf '\n' >> /etc/login.defs; printf 'ENCRYPT_METHOD\tSHA512\n' >> /etc/login.defs; fi; }
. /etc/os-release; echo "== $PRETTY_NAME, base value:"; grep -E '^[[:space:]]*ENCRYPT_METHOD' /etc/login.defs || echo "(unset)"
apply; echo "after:"; grep -E '^[[:space:]]*ENCRYPT_METHOD' /etc/login.defs
sed -i '/^[[:space:]]*ENCRYPT_METHOD/d' /etc/login.defs; echo "== same base with the key removed"; apply; echo "after:"; grep -E '^[[:space:]]*ENCRYPT_METHOD' /etc/login.defs
