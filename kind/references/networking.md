# Kind Networking, Ingress, and LoadBalancer

Sources: https://kind.sigs.k8s.io/docs/user/configuration/; https://kind.sigs.k8s.io/docs/user/ingress/; https://kind.sigs.k8s.io/docs/user/loadbalancer/; https://kind.sigs.k8s.io/docs/user/known-issues/

## Select the Exposure Mechanism

| Need | Mechanism |
|---|---|
| One local service or fixed node port | `extraPortMappings` + `NodePort` |
| Local HTTP/HTTPS routing through a controller | Ingress, or Cloud Provider KIND v0.9.0+ |
| Exercise `LoadBalancer` Service behavior | Cloud Provider KIND |
| Access a cluster service without persistent host exposure | `kubectl port-forward` |
| Direct node-IP access on Linux without Docker Desktop | Often available through the node container network |
| Direct node-IP access on Docker Desktop/WSL | Do not assume it; prefer mapped or proxied access |

## NodePort and Host Port Mapping

The node's `containerPort` and Service's `nodePort` must match:

```yaml
# kind config
kind: Cluster
apiVersion: kind.x-k8s.io/v1alpha4
nodes:
  - role: control-plane
    extraPortMappings:
      - containerPort: 30000
        hostPort: 8080
        listenAddress: "127.0.0.1"
        protocol: TCP
```

```yaml
# Service fragment
spec:
  type: NodePort
  ports:
    - port: 80
      targetPort: 8080
      nodePort: 30000
```

Traffic then reaches the service at `http://127.0.0.1:8080`. Binding to `0.0.0.0` is the default and exposes all host interfaces; choose loopback for local-only development.

## Ingress-Ready Cluster

The bundled [cluster.ingress-ready.yaml](../assets/cluster.ingress-ready.yaml) maps host ports 80 and 443 and labels the control-plane node `ingress-ready=true`. It is useful with an ingress controller whose deployment explicitly targets that label.

Cloud Provider KIND v0.9.0+ natively implements Ingress and Gateway API, so a separate third-party ingress controller is not required for that path.

## Cloud Provider KIND

1. Install a supported Cloud Provider KIND release or binary.
2. Run `cloud-provider-kind` on the host. It must access the same container runtime and have required network/port privileges.
3. Create the Service or Ingress and apply it.
4. Inspect status and the assigned IP.

```sh
# Install a reviewed release, not a moving latest reference.
go install sigs.k8s.io/cloud-provider-kind@v0.12.0
# Starting a host provider process is operator-confirmed.
cloud-provider-kind

kind create cluster --name lb
kubectl --context kind-lb get svc <service>
kubectl --context kind-lb get ingress <ingress>
```

The provider creates separate load-balancer containers for the cluster. The assigned IP is not guaranteed to be directly routable from every host, especially inside Docker Desktop's Linux VM.

Avoid binding `kubectl port-forward --address=0.0.0.0` unless the broader host/network exposure is intended.

The provider process creates and controls host-level load-balancer containers
and ports. Confirm the runtime, cluster name, network range, ports, and owner
before starting it. Stop at a plan if that boundary is shared or ambiguous.

## CNI and Proxy Decisions

- kindnetd is installed unless `disableDefaultCNI: true`.
- Install and validate a replacement CNI before expecting workloads to become ready.
- Choose a nonoverlapping pod/service subnet before creating the cluster.
- `kubeProxyMode: none` assumes another implementation replaces kube-proxy Service handling.
- Docker has incomplete IPv6 port-forwarding assumptions. For IPv6 workloads, prefer Service access through node IPv6, an appropriate proxy, or Cloud Provider KIND rather than assuming NAT-based host port publication.

## Verification Checklist

- The node `containerPort` matches the Service `nodePort`.
- The selected host port is free and binds only the intended address.
- A provider process is running for LoadBalancer or native ingress.
- The Service has endpoints and an expected LoadBalancer/Ingress status.
- Tests use the external host/loopback address, not `localhost` from an unrelated network namespace.
- Docker Desktop, VPN, firewall, and local subnet routing constraints were considered.
