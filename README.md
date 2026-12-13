# Quartz Vault Publisher

Helm chart and builder image to publish an [Obsidian](https://obsidian.md) vault stored on [Mega](https://mega.io) as a static site via [Quartz v5](https://quartz.jzhao.xyz/), served by nginx on Kubernetes.

## Architecture

1. **CronJob** (and optional install Job) runs the `quartz-builder` image:
   - `mega-get` downloads the vault from a public Mega folder link
   - Quartz builds Markdown → HTML into a staging directory
   - Files are atomically published to a PVC at `/site/current`
2. **Deployment** runs `nginx:alpine` and serves that directory
3. **HTTPRoute** (Gateway API) is the primary entrypoint; **Ingress** is optional/legacy

TLS is terminated on your Gateway (or Ingress controller) and managed outside this chart.

Quartz config lives in the chart (`chart/quartz.config.default.yaml`). Override `pageTitle` / `baseUrl` via values, or replace the whole file with `quartz.configOverride`.

Fonts: `fontOrigin: googleFonts` + `cdnCaching: false` downloads Google Fonts at **build** time into `/static/fonts/` (no Google at browser runtime).

## Build & push

From the repo root. Adjust `VERSION` / `OWNER` as needed.

```bash
VERSION=0.2.0
OWNER=felixzmn

# Login once (PAT with write:packages)
echo "$GITHUB_TOKEN" | docker login ghcr.io -u "$OWNER" --password-stdin

# --- Builder image -----------------------------------------------------------
IMAGE="ghcr.io/${OWNER}/docker/quartz-builder"

docker build \
  -t "${IMAGE}:${VERSION}" \
  -t "${IMAGE}:latest" \
  ./docker

docker push "${IMAGE}:${VERSION}"
docker push "${IMAGE}:latest"

# --- Helm chart (OCI under /helm) --------------------------------------------
helm package ./chart --version "${VERSION}" --app-version "5.5"
helm push "obsidian-quartz-${VERSION}.tgz" "oci://ghcr.io/${OWNER}/helm"
rm -f "obsidian-quartz-${VERSION}.tgz"
```

Published artifacts:

| Artifact | Reference |
| --- | --- |
| Builder image | `ghcr.io/felixzmn/docker/quartz-builder:0.1.0` (and `:latest`) |
| Helm chart | `oci://ghcr.io/felixzmn/helm/obsidian-quartz` |

Keep `chart/Chart.yaml` `version` in sync with `VERSION`, and keep `docker/quartz.config.default.yaml` in sync with `chart/quartz.config.default.yaml` when you change Quartz defaults.

## Install

Mega folder URLs include a decryption key in the `#...` fragment. Prefer a Secret:

```bash
kubectl create secret generic mega-vault \
  --from-literal=folderUrl='https://mega.nz/folder/XXXX#YYYY'
```

### From OCI

```bash
helm upgrade --install notes oci://ghcr.io/felixzmn/helm/obsidian-quartz \
  --version 0.1.0 \
  -f chart/values.example.yaml \
  --set mega.existingSecret=mega-vault \
  --set image.builder.tag=0.1.0
```

### From local chart

```bash
helm upgrade --install notes ./chart \
  -f chart/values.example.yaml \
  --set mega.existingSecret=mega-vault \
  --set image.builder.tag=0.1.0
```

### Gateway

The chart does **not** create a Gateway. Point `gateway.parentRefs` at an existing Gateway listener that already has TLS configured (see `chart/values.example.yaml`).

If the Gateway is in another namespace (e.g. `envoy`), its listener must allow routes from the release namespace:

```yaml
allowedRoutes:
  namespaces:
    from: All
```

```bash
kubectl describe httproute -n <namespace> <release-name>
# Status.Parents: Accepted=True, ResolvedRefs=True
```

### Legacy Ingress

```bash
--set gateway.enabled=false \
--set ingress.enabled=true \
--set ingress.className=nginx \
--set ingress.hosts[0].host=notes.example.com
```

## Persistence / affinity

Default PVC is `ReadWriteOnce`. The CronJob uses **required** pod affinity to the nginx pod so both share a node. The install hook Job uses **preferred** affinity so first install can still schedule before nginx is Ready.

For builder and server on different nodes, use `ReadWriteMany` and set:

```yaml
persistence:
  accessModes: [ReadWriteMany]
affinity:
  colocateBuilderWithServer: false
```

## Quartz configuration

| Value | Purpose |
| --- | --- |
| `quartz.pageTitle` | Site title |
| `quartz.baseUrl` | Host (no `https://`) for sitemap/RSS |
| `quartz.configOverride` | Full `quartz.config.yaml` replacement |

Default sync schedule: `0 */6 * * *`. Disable the install Job with `initialBuild.enabled=false` if you only want cron-driven syncs.
