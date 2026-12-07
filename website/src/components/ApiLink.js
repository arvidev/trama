import React from 'react';

/**
 * A link to the dartdoc of a package, served at /api/<package>/ next to the
 * site (see scripts/build-all.mjs). A plain anchor: the API reference is not
 * a Docusaurus route, and the same path works from every locale.
 */
export default function ApiLink({pkg, path = '', children}) {
  const href = pkg ? `/api/${pkg}/${path}` : '/api/';
  return <a href={href}>{children ?? <code>{pkg}</code>}</a>;
}
