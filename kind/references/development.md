# Kind Architecture and Contribution Guide

Sources: https://kind.sigs.k8s.io/docs/design/principles/; https://kind.sigs.k8s.io/docs/design/initial/; https://kind.sigs.k8s.io/docs/design/base-image/; https://kind.sigs.k8s.io/docs/design/node-image/; https://kind.sigs.k8s.io/docs/contributing/getting-started/; https://kind.sigs.k8s.io/docs/contributing/development/; https://kind.sigs.k8s.io/docs/contributing/project-scope/; https://kind.sigs.k8s.io/docs/contributing/1.0-roadmap/

## Mental Model

kind is a Go CLI and package set that creates Kubernetes “nodes” as containers using Docker, Podman, or nerdctl. It bootstraps clusters with kubeadm. Cluster state is principally represented by node containers, without a separate kind datastore.

The base image provides the environment in which a node image is built. A node image provides one Kubernetes version and the dependencies needed to run that cluster role. Treat these images as release-matched contracts; internals are not stable APIs.

kind favors:

- existing Kubernetes tooling over reimplementation
- Kubernetes-style versioned APIs and configuration
- hermetic, repeatable tests
- graceful behavior when optional components are missing
- automation and stable CLI workflows

The [initial design](https://kind.sigs.k8s.io/docs/design/initial/) is historical and explicitly warns its implementation details can be outdated. The roadmap and project-scope pages record historical priorities and non-goals; do not convert them into current feature guarantees.

## Contributor Entry

1. Read the Kubernetes community guidelines and sign the CNCF CLA for the GitHub account.
2. Search existing issues and discussions.
3. Discuss enhancements in an issue before implementing a substantial feature or submitting a PR.
4. Use `good first issue` and `help wanted` labels to find scoped work.
5. Keep changes aligned with kind's local testing, development, and CI focus.

The documented historical priority order is bootstrapping kind, testing Kubernetes, testing applications, bootstrapping Cluster API, then extended testing. It remains context, not a release contract.

## Development Commands

```sh
make build
make test
make unit
make integration
make verify
make lint
make shellcheck
make generate
make update
```

- `make build` writes `bin/kind`.
- Use the narrowest relevant checks during iteration, then the applicable broader verification target.
- `make generate` updates generated code; review its diff.
- `make update` runs automated updates.
- `hack/ci/e2e.sh` uses a local Kubernetes checkout and is intended for end-to-end Kubernetes testing.
- CI uses Kubernetes Prow primarily, with GitHub Actions experimentation for alternative providers.

## Image Development

Base-image changes are infrequent and can affect every node image:

```sh
make -C images/base quick
TAG=my-test make -C images/base quick
kind build node-image --base-image=kindest/base:my-test
```

Test both base-image and resulting node-image behavior. Maintainers own cross-architecture publishing and changes to default images. Do not hand-edit published image references without release-level verification.

## Documentation

- Sources: `site/content/`
- Static assets: `site/static/`
- Local preview: `make -C site serve`
- Pull requests also expose a Netlify preview.

Summarize operational behavior, version caveats, and diagnostic paths. Do not promise unsupported node-image internals or mirror large implementation snippets.

## Contribution Definition of Done

- The issue or design discussion establishes intended scope.
- Tests cover changed behavior at the appropriate layer.
- Generated files are current where applicable.
- Lint, unit, integration, docs, or image checks relevant to the change pass.
- Behavior is verified with a release-compatible runtime and node image.
- User-visible behavior and configuration changes are documented.
- Historical documents are not presented as authoritative current behavior.
