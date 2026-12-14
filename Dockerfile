# Build stage: full Go toolchain, pinned by digest.
FROM golang:1.27.3@sha256:e519d3b0a5b285e5aa53ab9eef02bc6bbb9cb04608389b743a136a9ce75f0d1e AS build
WORKDIR /src
COPY main.go .
# Static binary so it runs on distroless/static (no libc).
RUN CGO_ENABLED=0 GOOS=linux go build -ldflags="-s -w" -o main main.go

# Final stage: minimal distroless image (~2MB + binary), pinned by digest.
FROM gcr.io/distroless/static-debian12:nonroot@sha256:afa5c872c891853ca7fcf1f12c3edb23f7eeef36189728842dd51042ff57f7ab
COPY --from=build /src/main /main
EXPOSE 4444
# Distroless has no wget/curl, so the binary checks itself.
HEALTHCHECK --interval=10s --timeout=2s --start-period=5s --retries=3 CMD ["/main", "-healthcheck"]
ENTRYPOINT ["/main"]
