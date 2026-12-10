# The trama server of the local server: one static executable on an empty
# image, run as a non-root user. trama_core comes from pub.dev.
FROM dart:stable AS build
WORKDIR /server
COPY pubspec.yaml ./
RUN dart pub get
COPY bin ./bin
COPY lib ./lib
RUN mkdir -p /out/data \
 && dart pub get --offline \
 && dart compile exe bin/trama_server.dart -o /out/trama_server

FROM scratch
COPY --from=build /runtime/ /
COPY --from=build /out/trama_server /bin/trama_server
COPY --from=build --chown=65532:65532 /out/data /data
USER 65532:65532
ENV PORT=8080 TRAMA_DATA_DIR=/data
EXPOSE 8080
HEALTHCHECK --interval=5s --timeout=3s --start-period=5s --retries=10 \
  CMD ["/bin/trama_server", "healthcheck"]
ENTRYPOINT ["/bin/trama_server"]
