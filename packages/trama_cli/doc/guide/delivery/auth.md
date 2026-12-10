<!-- Generated from https://trama.arvidev.com/docs/delivery/auth/; edit the site. -->

# Authentication

When the screens are not public, the server asks for a token. `BearerAuthSource` sends the token of the user and renews it once when the server answers `401`.

Screens go in the folder of the screens; app code goes in `lib/` of the app (`app/lib/` with good practices).

```dart
TramaFlutter(
  registry: registry,
  remote: BearerAuthSource(
    HttpTramaSource(Uri.parse('https://screens.example.com/trama/')),
    token: () => auth.accessToken, // null when signed out: no header
    onUnauthorized: auth.refresh, // runs once on a 401, then the request is retried
  ),
  bundled: const AssetSource('assets/trama'),
  cache: StorageCache(FileStorage(cacheDir), key: cacheKey),
)
```

`auth` is your sign-in code. What the server receives:

```text
GET /trama/foo/manifest.json   authorization: Bearer expired   → 401
GET /trama/foo/manifest.json   authorization: Bearer good      → 200
GET /trama/foo/files/details.d06f12b838c1.json   authorization: Bearer good
```

It wraps any source, `CapabilitiesHeader` included: `BearerAuthSource(CapabilitiesHeader(HttpTramaSource(...), registry.capabilities), ...)`.

The token of the screens and the token of the services are separate: services get theirs from a middleware ([Services](https://trama.arvidev.com/docs/app/services/)).

## Next

[Versions of the app](https://trama.arvidev.com/docs/delivery/versions/)

Source: https://trama.arvidev.com/docs/delivery/auth/
