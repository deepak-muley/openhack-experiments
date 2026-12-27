# kube-portal lab app

kube-portal is a small Go HTTP service that stands in for a Kubernetes platform UI.

## What it does

- Serves a simple dashboard at `/`
- Reports health at `/healthz`
- Lists tenant namespaces and Deployments from the in-cluster API, or demo data when it is not running in a cluster
- Shows sample platform logs
- Stores a short note per tenant

On kind, the ServiceAccount `kube-portal` can list namespaces, nodes, and Deployments. Tenant workloads live in `team-alpha` and `team-beta`.

## Why it exists

OpenHack needs a real source tree and, for a pentest, a real HTTP service. A platform-shaped app makes the Kubernetes link concrete: the same process reads the cluster API and is reachable on a NodePort.

## Review themes

The app is written so a source scan has platform-relevant themes to inspect:

- How the tenant for a request is chosen
- How a log file name is turned into a path
- Whether diagnostic routes require authentication
- Whether login redirects stay on this site
- How tenant notes are rendered in the browser
- Whether credentials appear in source

These are lab review themes, not a production checklist. Do not copy this app into a shared environment.

## Run modes

| Mode | Command | URL | Cluster data |
| --- | --- | --- | --- |
| Demo | `make run-local` | http://127.0.0.1:8080 | Built-in tenant names |
| kind | `make kind-up` | http://127.0.0.1:30080 | Live Deployments |

## Image and Service

`scripts/kind-up.sh` builds `kube-portal:lab` and loads it into kind. The Service is NodePort `30080`, mapped to the host by `deploy/kind/kind-config.yaml`.
