# Kind Platform and Runtime Guide

This reference is informational. It does not authorize the agent to change a
host. Commands that alter Windows features, WSL, user services, daemon
configuration, kernel modules, sysctls, firewall policy, security policy, or
container-runtime state require the host owner’s explicit confirmation for the
exact host and value.

Sources: https://kind.sigs.k8s.io/docs/user/rootless/; https://kind.sigs.k8s.io/docs/user/using-wsl2/; https://kind.sigs.k8s.io/docs/user/known-issues/

## Provider Support

kind auto-detects Docker, Podman, or nerdctl. Rootless support begins with kind 0.11. Minimums documented for rootless use:

- Docker 20.10
- Podman 3.0
- nerdctl 1.7
- containerd 1.7+ for nerdctl

Rootless hosts need cgroup v2 with CPU controller delegation. Inspect:

```sh
docker info       # or podman info / nerdctl info
systemctl --version
cat /sys/fs/cgroup/cgroup.controllers
```

systemd 252+ delegates by default. Older systems can require `Delegate=yes` for user services and a daemon reload. User changes require authorization and may need logout/login or cluster recreation.

## Rootless Configuration Checklist

- Configure `DOCKER_HOST=unix://${XDG_RUNTIME_DIR}/docker.sock` for rootless Docker.
- Set `KIND_EXPERIMENTAL_PROVIDER=podman` or `nerdctl` when explicit selection is required.
- Check `ip6_tables`, `ip6table_nat`, `ip_tables`, and `iptable_nat` when ingress or Gateway networking is broken.
- Podman may need `pids_limit = 65536`.
- Raise host inotify limits when “too many open files” appears:

  ```text
  fs.inotify.max_user_watches = 524288
  fs.inotify.max_user_instances = 512
  ```

- Prefer host ports such as 8080 and 8443 over weakening privileged-port restrictions.
- If Podman needs delegation, run kind through a user `systemd-run --scope`; the rootless guide uses `-p Delegate=yes` where needed.
- If a node appears booted but waits for the Podman `Multi-User System` message, the guide suggests Podman's `k8s-file` log driver followed by cluster recreation.
- Rootless support has limitations around block storage, NFS, and OverlayFS on older kernels.

All sysctl, service-manager, and daemon changes affect the host. Inspect current values and obtain authorization before editing.

## WSL2

Use Windows with a Linux distribution on WSL2 and Linux containers. A VM nested under Hyper-V/Windows Server may need Windows virtualization features and adequate CPU, memory, and disk allocations.

Typical setup:

1. Enable WSL and VirtualMachinePlatform.
2. Reboot, set WSL's default version to 2, and install/update a distro.
3. Use Docker Desktop's WSL backend or a working Linux Docker engine inside WSL.
4. Verify the provider with `docker info` inside the distro.
5. Create a kind cluster and expose a Service with a mapped NodePort.

```powershell
wsl --list --verbose
wsl --set-default-version 2
wsl --set-version <distro> 2
wsl --terminate <distro>
```

The official service example maps node port 30000 to host port 30000 and tests an nginx deployment with `curl localhost:30000`. Windows-side reachability can vary by WSL networking mode and runtime.

`sessionAffinity: ClientIP` requires the kernel's `xt_recent` facility. Verify the installed WSL kernel before following the guide's custom-kernel instructions; WSL and kernel details are version-sensitive.

The project does not promise support for WSL kernel/cgroup problems. Escalate by capturing runtime information, WSL version, distro/kernel details, retained nodes, and exported logs.

## Windows Containers and Desktop Networking

- kind requires Linux containers on Windows. Windows containers cannot provide Docker-in-Docker behavior required by kind.
- Docker Desktop runs Linux containers inside a VM; direct host access to node IPs is generally unavailable.
- Use `extraPortMappings`, a network proxy, Cloud Provider KIND, or environment-specific routing.
- Keep API-server exposure loopback unless required otherwise.

## Host Constraints

- Snap Docker may not access `$TMPDIR`; set it under the user's home to a writable path.
- Old Linux kernels lacking cgroup namespaces cannot support kind's private cgroup namespace behavior; upgrade the OS/kernel or use a newer VM.
- Unsupported CPU architectures need custom base and node images; prebuilt images currently target AMD64/ARM64.
- ChromeOS/LXC requires nesting and the documented `KubeletInUserNamespace` feature gate. Treat that feature gate as platform-specific and test the Kubernetes version.
- AppArmor, firewall, and SELinux policy changes should be treated as host security changes, not default kind setup.
