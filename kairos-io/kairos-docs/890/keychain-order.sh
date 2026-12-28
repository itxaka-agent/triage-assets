#!/bin/sh
# Runs inside a throwaway container. Each location holds an auth file whose
# user name is the name of the location, so the output shows which one won.
set -e
mk() { mkdir -p "$(dirname "$1")"; printf '{"auths":{"registry.example.com":{"auth":"%s"}}}' "$(printf '%s:pw' "$2" | base64)" > "$1"; }
n=0
fresh() { n=$((n+1)); B=/tmp/kc$n; mkdir -p $B/home $B/xdgconfig $B/xdgruntime $B/dockercfg $B/regauth; }
run() { echo "\$ $1"; env -i PATH=$PATH HOME=$B/home XDG_CONFIG_HOME=$B/xdgconfig XDG_RUNTIME_DIR=$B/xdgruntime $2 /w/out/keychain; }
fresh; mk $B/xdgconfig/.docker/config.json xdg-config-docker
run "only \$XDG_CONFIG_HOME/.docker/config.json exists (what the page lists first)" ""
fresh; mk $B/home/.docker/config.json home-docker; mk $B/xdgruntime/containers/auth.json xdg-runtime-podman
run "\$HOME/.docker/config.json and \$XDG_RUNTIME_DIR/containers/auth.json exist" ""
fresh; mk $B/dockercfg/config.json docker-config-env
run "only \$DOCKER_CONFIG/config.json exists" "DOCKER_CONFIG=$B/dockercfg"
fresh; mk $B/regauth/auth.json registry-auth-file; mk $B/xdgruntime/containers/auth.json xdg-runtime-podman
run "\$REGISTRY_AUTH_FILE and \$XDG_RUNTIME_DIR/containers/auth.json exist" "REGISTRY_AUTH_FILE=$B/regauth/auth.json"
fresh; mk $B/xdgruntime/containers/auth.json xdg-runtime-podman; mk $B/xdgconfig/containers/auth.json xdg-config-podman
run "\$XDG_RUNTIME_DIR and \$XDG_CONFIG_HOME containers/auth.json exist" ""
fresh; mk $B/xdgconfig/containers/auth.json xdg-config-podman
run "only \$XDG_CONFIG_HOME/containers/auth.json exists" ""
