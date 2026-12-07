# The Tramarket back end: the exported screens and the JSON API on :8790.
FROM dart:stable AS build
WORKDIR /server
COPY pubspec.yaml ./
# Inside the repository the package resolves with the pub workspace; here
# it resolves alone.
RUN sed -i '/^resolution: workspace/d' pubspec.yaml && dart pub get
COPY bin ./bin
COPY lib ./lib
RUN dart pub get --offline && dart compile exe bin/server.dart -o /server/market_server

FROM scratch
COPY --from=build /runtime/ /
COPY --from=build /server/market_server /bin/market_server
ENV PORT=8790 TRAMA_DIR=/data/trama
EXPOSE 8790
ENTRYPOINT ["/bin/market_server"]
