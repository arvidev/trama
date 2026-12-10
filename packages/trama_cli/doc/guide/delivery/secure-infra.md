<!-- Generated from https://trama.arvidev.com/docs/delivery/secure-infra/; edit the site. -->

# A secure remote infrastructure

A minimal sketch of a secure delivery, with what trama does on the app side and what your infrastructure decides.

> **This is not a design for your company:** Identity, network, keys, storage, CDN, monitoring and costs depend on your context. Look for an architect to design the infrastructure you need; this page only shows where trama fits in it.

(A diagram on the site: https://trama.arvidev.com/docs/delivery/secure-infra/)

## What trama does

- The export checks every screen against the catalog and, with `--require-compatible` , against the released apps.
- The app sends the token ( `BearerAuthSource` ), checks the SHA-256 of every file against the manifest, keeps an encrypted cache and falls back to the copy in the assets.
- A screen can only use what the registry of the app has: the JSON never runs code of its own.

## What your infrastructure decides

- Who signs in and how tokens are issued and checked.
- Who may read each namespace, and who may publish.
- Where the files live, how they are copied and rolled back, and how long old candidates stay.
- Limits, logs and alerts.

## Next

[Errors and observability](https://trama.arvidev.com/docs/delivery/errors/)

Source: https://trama.arvidev.com/docs/delivery/secure-infra/
