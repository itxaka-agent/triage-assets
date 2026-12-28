#!/bin/sh
# QA probe for kairos-docs#917: k0s version and kairos-agent validate in each image the page names
set -u
for img in quay.io/kairos/hadron:v0.6.3-standard-amd64-generic-v4.9.3-k0s-v1.37.4-k0s.0 quay.io/kairos/hadron:v0.6.3-standard-amd64-generic-v4.7.0-k0s-v1.37.2-k0s.1; do
  echo "### image: $img"
  docker pull -q "$img"
  docker run --rm --name qa917-probe -v "$PWD/cfg:/cfg:ro" --entrypoint /bin/sh "$img" -c '
    echo "\$ k0s version"; k0s version
    echo "\$ grep KAIROS_VERSION /etc/kairos-release"; grep -E "^KAIROS_(VERSION|RELEASE)=" /etc/kairos-release
    for f in /cfg/block1.yaml /cfg/block3.yaml /cfg/block4.yaml; do
      echo "\$ kairos-agent validate $f"; kairos-agent validate "$f"; echo "exit=$?"
    done'
done
