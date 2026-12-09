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
