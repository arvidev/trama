# The Tramarket back end: the JSON API (bin/api.dart) and the gateway
# (bin/gateway.dart), two executables in one image; docker-compose.yml
# picks one per service.
FROM dart:stable AS build
WORKDIR /server
COPY pubspec.yaml ./
# Inside the repository the package resolves with the pub workspace; here
# it resolves alone, without its dev_dependencies (the last section).
RUN sed -i '/^resolution: workspace/d; /^dev_dependencies:/,$d' pubspec.yaml \
 && dart pub get
COPY bin ./bin
COPY lib ./lib
RUN dart pub get --offline \
 && dart compile exe bin/api.dart -o /server/market_api \
 && dart compile exe bin/gateway.dart -o /server/market_gateway

FROM scratch
COPY --from=build /runtime/ /
COPY --from=build /server/market_api /bin/market_api
COPY --from=build /server/market_gateway /bin/market_gateway
USER 65532:65532
