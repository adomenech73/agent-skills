# Kind Images and Registries

Sources: https://kind.sigs.k8s.io/docs/user/quick-start/; https://kind.sigs.k8s.io/docs/user/local-registry/; https://kind.sigs.k8s.io/docs/user/private-registries/; https://kind.sigs.k8s.io/docs/user/working-offline/

## Node Images

- kind node images combine a base image with Kubernetes artifacts and cluster dependencies.
- Use the exact images published with the chosen kind release. Compatibility with another kind release is best effort.
- Pin the digest for reproducibility and security.
- Published architectures are AMD64 and ARM64. Other architectures require building base and node images.
- Do not depend on image-internal paths, services, package versions, or tooling as stable interfaces.

For v0.33.0, the default digest is:

```text
kindest/node:v1.37.0@sha256:a1ed56cfb0e7b93589bdf97c8cd566405a265939e3620fc4f5de89adff580ae5
```

Consult the release notes rather than guessing available Kubernetes image tags.

## Sideload Application Images

```sh
docker build -t my-app:dev-123 .
kind load docker-image my-app:dev-123 --name dev
kind load image-archive /path/my-images.tar --name dev
```

- Always target the named cluster.
- Set workload `imagePullPolicy: IfNotPresent` or `Never`.
- Avoid `:latest` and omitted tags because Kubernetes defaults these to `Always`.
- Confirm contents with `docker exec <node-container> crictl images`.
- A `content digest ... not found` error with Docker's containerd image store can be addressed by saving a single target platform:

  ```sh
  docker image save --platform linux/amd64 \
    --output image.tar my-app:dev-123
  kind load image-archive image.tar --name dev
  ```

  Substitute the node architecture. Disabling Docker's containerd image store is a broader, host-wide alternative.

## Local Registry

The official pattern runs `registry:3`, normally publishing host loopback `127.0.0.1:5001` to registry port 5000. Each node uses a containerd certificate directory alias so image pulls for `localhost:5001` route through the `kind` network to `kind-registry:5000`. A ConfigMap in `kube-public/local-registry-hosting` advertises the endpoint.

```sh
docker tag my-app:dev-123 localhost:5001/my-app:dev-123
docker push localhost:5001/my-app:dev-123
kubectl --context kind-dev create deployment my-app \
  --image=localhost:5001/my-app:dev-123
```

Namespace rules:

- Host/client image references: `localhost:5001/image:tag`
- containerd on a node maps that name to `http://kind-registry:5000`
- A process inside a pod reaches the registry as `kind-registry:5000`, not `localhost`

Use the official script for the complete workflow:

```text
https://kind.sigs.k8s.io/examples/kind-with-registry.sh
```

Node images from kind v0.27.0+ do not need the legacy `config_path` patch. Podman may require an explicitly insecure registry or a non-TLS push setting.

## Private Registry

Prefer a Kubernetes `imagePullSecret`; it is portable and scoped to workloads. Alternatives include:

1. Pull the image on the host and load it into the kind cluster.
2. Mount a valid kubelet/containerd Docker config into each node at `/var/lib/kubelet/config.json`.

Gotchas for node credentials:

- A config containing only `credsStore` or `credHelpers` is insufficient inside a node where those host helpers are unavailable.
- The mounted file needs usable `auths` credentials.
- Base64 auth values are sensitive, not encrypted.
- Short-lived tokens must be refreshed.
- Dynamically changed node credentials require kubelet restart on each node.
- Custom CA material can be mounted for containerd, but use the v0.27.0+ certificate-directory mechanism instead of obsolete registry patches.

Never commit registry credentials to a skill, manifest, or cluster config.

## Offline Preparation

Before disconnecting:

1. Save the kind binary and verify `kind version`.
2. Save kubectl if it is not already available.
3. Pull and digest-pin every candidate node image.
4. Pull every workload, controller, registry, CNI, ingress, metrics, and provider image.
5. Determine and preload the multi-control-plane load-balancer image for the selected kind release.
6. Export with the runtime's image-save/archive operation and transfer the archives.
7. Load images into the offline runtime and create with `--image`.

Verify that all deployments, jobs, hooks, and init containers have non-pulling image policies and locally available images. A prior successful online source build is useful evidence but does not establish a complete offline dependency set.
