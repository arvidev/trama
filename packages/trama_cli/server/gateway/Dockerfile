# The gateway of the local server: one static executable on an empty image.
FROM dart:stable AS build
WORKDIR /gateway
COPY pubspec.yaml ./
RUN dart pub get
COPY bin ./bin
RUN dart compile exe bin/gateway.dart -o /gateway/gateway

FROM scratch
COPY --from=build /runtime/ /
COPY --from=build /gateway/gateway /bin/gateway
USER 65532:65532
EXPOSE 8080
ENTRYPOINT ["/bin/gateway"]
