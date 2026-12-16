#!/bin/sh
# Runs the hadron make test targets and prints one result line for each.
fail=0
for t in test-render test-image-tags test-workflow-gates test-source-checksums \
         test-patch-headers test-image-inputs test-copy-context \
         test-updatecli-sources test-autobumper-changelog test-module-signing; do
  make "$t" > /tmp/out.log 2>&1
  rc=$?
  echo "== make $t: rc=$rc: $(tail -1 /tmp/out.log | cut -c1-80)"
  [ "$rc" -eq 0 ] || fail=1
done
exit "$fail"
