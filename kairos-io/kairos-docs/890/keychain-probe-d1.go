package main

import (
	"fmt"
	"os"
	"path/filepath"

	"github.com/google/go-containerregistry/pkg/authn"
	"github.com/google/go-containerregistry/pkg/name"
)

func w(p, user string) {
	os.MkdirAll(filepath.Dir(p), 0o755)
	os.WriteFile(p, []byte(`{"auths":{"reg.example":{"username":"`+user+`","password":"x"}}}`), 0o600)
}

func who() string {
	r, _ := name.NewRegistry("reg.example")
	a, err := authn.DefaultKeychain.Resolve(r)
	if err != nil {
		return "error: " + err.Error()
	}
	if a == authn.Anonymous {
		return "anonymous"
	}
	c, _ := a.Authorization()
	return c.Username
}

func main() {
	home, _ := os.UserHomeDir()
	os.Setenv("XDG_RUNTIME_DIR", "/run/u")
	w("/run/u/containers/auth.json", "podman-runtime")
	w(filepath.Join(home, ".config/containers/auth.json"), "podman-config")
	os.MkdirAll("/empty", 0o755)

	os.Setenv("DOCKER_CONFIG", "/empty")
	fmt.Println("no home file, DOCKER_CONFIG=/empty:", who())

	w(filepath.Join(home, ".docker/config.json"), "home-docker")
	fmt.Println("home file, DOCKER_CONFIG=/empty:   ", who())

	os.Unsetenv("DOCKER_CONFIG")
	fmt.Println("home file, DOCKER_CONFIG unset:    ", who())
}
