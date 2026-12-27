# How OpenHack compares with cluster scanners

OpenHack is an AI security scanner for **application source** and **running web apps**. Trivy, Grype, kube-linter, Kubescape, and [k8s-cluster-posture](https://github.com/deepak-muley/k8s-cluster-posture) are **deterministic scanners** for images, manifests, or a live cluster.

They overlap only at the edges. Use them together. Do not treat OpenHack as a replacement for a cluster posture scan.

## What each tool looks at

| Tool | Input | What it reports | Needs an LLM | Typical use |
| --- | --- | --- | --- | --- |
| OpenHack source scan | A source tree | AI-reviewed code findings, evidence, written proof of concept | Yes | App bugs: authz, injection, path handling, secrets in code |
| OpenHack pentest | A running HTTP app you authorize | Reproduced web findings from a Docker sandbox | Yes | Runtime check of the same app |
| Trivy | Images, filesystem, Kubernetes | CVEs, misconfig, secrets, some RBAC | No | Image and cluster vulnerability scan |
| Grype | Images or SBOMs | CVEs | No | Image vulnerability scan |
| kube-linter | YAML / Helm | Static Kubernetes lint | No | CI on manifests before apply |
| Kubescape | Live cluster or manifests | NSA, MITRE, CIS, and related controls | No | Cluster compliance score |
| k8s-cluster-posture | Live cluster API | Native Kubernetes security controls, plus Trivy and Kubescape when installed | No | One read-only cluster report |

## kube-portal in this lab

kube-portal is a platform dashboard. It lists tenant Deployments from the Kubernetes API and serves HTTP.

A cluster scanner can see:

- the portal ServiceAccount and ClusterRole
- the NodePort Service
- tenant Deployments and images
- missing NetworkPolicy, Pod Security labels, resource limits, and similar cluster facts

A cluster scanner cannot see:

- tenant ID taken from a request header
- log file names joined onto a directory
- an unauthenticated debug route
- notes rendered as HTML
- a hardcoded lab token in Go source

OpenHack can review those application issues. It does not list ClusterRoles, score CIS, or scan image CVEs.

That split is why this repository deploys kube-portal onto kind **and** points you at `k8s-cluster-posture` for the cluster.

## OpenHack versus Trivy

Trivy is the right tool for "which CVEs are in this image?" and many Kubernetes misconfigurations. `trivy k8s` is already an optional collector in `k8s-cluster-posture`.

OpenHack does not query a CVE database. If kube-portal used an old base image, Trivy would report that. If a handler trusts `X-Tenant`, Trivy would not report that.

Run Trivy on images and the cluster. Run OpenHack on the app source.

## OpenHack versus Grype

Grype is a focused image and SBOM vulnerability scanner. It is narrower than Trivy and unrelated to OpenHack. Use Grype or Trivy for CVEs. Use OpenHack for code and HTTP behavior.

## OpenHack versus kube-linter

kube-linter reads manifests and flags unsafe Kubernetes fields: privileged pods, missing limits, writable root filesystems, and similar. It never reads Go or JavaScript.

`deploy/k8s/portal.yaml` is kube-linter input. `apps/kube-portal/*.go` is OpenHack input.

kube-linter belongs in CI on every manifest change. OpenHack belongs on application pull requests, with a model and a time budget.

## OpenHack versus Kubescape

Kubescape scores a cluster against frameworks such as NSA, MITRE, and CIS. `k8s-cluster-posture` already runs Kubescape when the binary is on `PATH`.

Kubescape will not explain a tenant isolation bug in kube-portal. OpenHack will not produce a CIS score.

## OpenHack versus k8s-cluster-posture

`posture` is a read-only Go scanner. It uses the current kubeconfig, checks Kubernetes security topics the API can show, optionally runs Trivy and Kubescape, and writes JSON and Markdown. Host-only facts stay `not_assessable`. Findings are deterministic. The same cluster snapshot produces the same native results.

OpenHack is a local AI harness. It maps a codebase, reviews it in passes, challenges candidate findings, and can pentest a running web app from Docker. Results depend on the model. Scans take longer and need a provider. Source excerpts go to that provider unless the provider is local.

| | k8s-cluster-posture | OpenHack |
| --- | --- | --- |
| Scope | Live cluster | App source, optional web pentest |
| Method | API lists and optional scanner JSON | LLM agents with tools |
| Repeatability | High | Model-dependent |
| Cluster RBAC / PSS / NetworkPolicy | Yes | No |
| Image CVEs | Yes, through Trivy | No |
| App authz and handler bugs | No | Yes |
| Read-only | Yes | Source scan reads code; pentest sends HTTP |
| CI gate | `--fail-on high` | `--fail-on high` after a completed scan |
| License of the tool | This lab's companion repo | AGPL-3.0 |

## Should OpenHack be an option in k8s-cluster-posture?

**No. Do not add OpenHack as a `posture scan` collector.**

Reasons:

1. **Different object.** `posture` scans a cluster. OpenHack scans a source tree or a URL. A kubeconfig is not enough to run OpenHack.
2. **Different contract.** Native, Trivy, and Kubescape collectors are local, read-only, and deterministic. OpenHack needs a model, can take tens of minutes, and a pentest is active testing.
3. **Different failure modes.** A missing `trivy` binary is skipped. A missing model, a tool-calling failure, or a spend limit is a different class of error and does not belong in the same report merge.
4. **License and process.** OpenHack is AGPL-3.0. Shelling out to it from `posture` would mix licenses and install paths into a small Go CLI.
5. **Safety.** `posture` is safe to run against a cluster with a read-only role. An OpenHack pentest must stay behind OpenHack's own authorization prompt.

A useful later change in `k8s-cluster-posture` is documentation only: after a cluster report, point at the application repository and run OpenHack there. Keep the binaries separate.

If you want one lab script that runs both, put that script in this experiments repository, not inside `posture`.

## Suggested order for a platform review

1. kube-linter on manifests
2. Trivy or Grype on images
3. `posture scan` on the live cluster, with Trivy and Kubescape if installed
4. OpenHack source scan on each application repository
5. OpenHack pentest only for a running app you are authorized to test

This lab covers steps 3 through 5 for kube-portal on kind.
