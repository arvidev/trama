# syntax=docker/dockerfile:1
# The trama server: one static executable on an empty image, run as a
# non-root user. Build it from the root of the repository (it needs
# packages/trama_core too); docker-compose.yml does that for you:
#
#   docker build -f packages/trama_server/Dockerfile -t trama-server .
#
# Dockerfile.dockerignore keeps the context to the two packages.
ARG DART_IMAGE=dart:stable

FROM ${DART_IMAGE} AS build
WORKDIR /src
COPY packages/trama_core/pubspec.yaml packages/trama_core/
COPY packages/trama_server/pubspec.yaml packages/trama_server/
# Inside the repository the packages resolve with the pub workspace; here
# they resolve alone, without their dev_dependencies, trama_core from its
# folder.
WORKDIR /src/packages/trama_server
RUN sed -i '/^resolution: workspace/d; /^dev_dependencies:/,$d' \
      pubspec.yaml ../trama_core/pubspec.yaml \
 && printf 'dependency_overrides:\n  trama_core:\n    path: ../trama_core\n' \
      > pubspec_overrides.yaml \
 && dart pub get
COPY packages/trama_core/lib /src/packages/trama_core/lib
COPY packages/trama_server/lib lib
COPY packages/trama_server/bin bin
RUN mkdir -p /out/data \
 && dart pub get --offline \
 && dart compile exe bin/trama_server.dart -o /out/trama_server

FROM scratch
# The C runtime, CA certificates (for the JWKS URL) and time zone data
# that a Dart executable needs.
COPY --from=build /runtime/ /
COPY --from=build /out/trama_server /bin/trama_server
# The data volume: a named volume starts with this folder and its owner.
COPY --from=build --chown=65532:65532 /out/data /data
USER 65532:65532
ENV PORT=8080 TRAMA_DATA_DIR=/data
EXPOSE 8080
HEALTHCHECK --interval=15s --timeout=3s --start-period=5s --retries=3 \
  CMD ["/bin/trama_server", "healthcheck"]
ENTRYPOINT ["/bin/trama_server"]
