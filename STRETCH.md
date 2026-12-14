# Stretch tasks

All three stretches are in the `Dockerfile`.

## 1. Multi-stage build
The build stage uses `golang:1.27.3` and compiles a static binary
(`CGO_ENABLED=0 GOOS=linux`). The final stage is `gcr.io/distroless/static-debian12`,
so the image is a few MB instead of about 800MB.

## 2. HEALTHCHECK
Distroless has no shell, `wget` or `curl`. So the app binary has a `-healthcheck`
flag that requests `http://localhost:4444/` and exits 0 or 1.
`HEALTHCHECK --interval=10s --timeout=2s CMD ["/main", "-healthcheck"]`.

**Docker Swarm** acts on this signal. A task (container) whose status becomes
`unhealthy` is killed, and Swarm starts a replacement to keep the replica count.
During a `docker service update` rolling update, Swarm waits for the new task to be
`healthy` before going on to the next one. With `--update-failure-action rollback`,
a new version that never gets healthy is rolled back. (Kubernetes ignores the
Dockerfile HEALTHCHECK and uses its own liveness and readiness probes. Plain
`docker run` only reports the status and does not restart the container.)

## 3. Pinned by digest
Both stages are pinned as `image:tag@sha256:...`.

- **Failure it prevents:** tags can be moved. If `golang:1.27.3` is pushed again
  (for example a rebuilt base with a different Debian, or a compromised upstream
  account pushing a malicious image), an unpinned build quietly picks up different
  bytes. Build N and N+1 can then behave differently from the same commit. A digest
  is content-addressed, so the build gets exactly the image that was reviewed, or fails.
- **Inconvenience:** you no longer get security patches automatically. When the
  upstream image is rebuilt to fix a CVE, you have to look up the new digest and bump
  it by hand, or use a bot such as Renovate or Dependabot. Digests are also hard to
  read and review.

# Stretch tasks: deploy to Kubernetes

All three stretches are in `k8s/`.

## 1. Liveness and readiness probes (`k8s/pod.yaml`)
Both probes send `GET /` to port 4444, but a failure has a different result:

- **Liveness** controls restarts. After 3 failures in a row the kubelet kills the
  container and starts it again. Readiness never restarts anything.
- **Readiness** controls traffic. While it fails, the Pod is marked not Ready and is
  taken out of the Service's endpoints, but the container keeps running. Liveness
  does not stop traffic from being sent to the Pod.

The pipeline also uses readiness: `kubectl wait --for=condition=Ready` only passes
once the app is answering on :4444, not just when the process has started.

## 2. Resource requests and limits (`k8s/pod.yaml`)
The container requests 32Mi of memory and is limited to 64Mi.

- **Neither set:** the scheduler counts the Pod as using 0 memory, so it can put too
  many Pods on one node. Nothing caps a memory leak either. The Pod's QoS class is
  `BestEffort`, so it is among the first to be evicted when the node runs low.
- **Only limits set:** Kubernetes copies the limit into the request. The Pod then
  reserves its worst-case memory all the time, so nodes look full while they are
  mostly idle, and new Pods can get stuck in `Pending` with `Insufficient memory`.

## 3. Service (`k8s/service.yaml`)
A ClusterIP Service named `myapp` selects `app: myapp` and targets port 4444.

- **Why Pod IPs are a bad target:** they don't last. Each pipeline run deletes and
  recreates the Pod, and the new one usually gets a different IP, so a client that
  saved the old IP breaks on every deploy.
- **What the Service gives you:** a stable virtual IP and DNS name
  (`myapp.default.svc.cluster.local`). It tracks the Pods matching the label and only
  sends traffic to the Ready ones. With several replicas it also load-balances.
