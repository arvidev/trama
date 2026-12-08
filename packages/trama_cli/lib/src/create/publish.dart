/// Where `trama create --publish` uploads the exported screens.
///
/// The script it adds is `templates/publish/trama_publish.sh.tmpl`, and the
/// jobs that run it are the `{{#publish}}` sections of the CI templates
/// (`templates/ci/`).
enum Publish {
  /// Amazon S3, with the `aws` CLI.
  s3('Amazon S3', 'with the official CLI of Amazon S3'),

  /// Google Cloud Storage, with the `gcloud` CLI.
  gcs('Google Cloud Storage', 'with the official CLI of Google Cloud Storage'),

  /// Azure Blob Storage, with the `az` CLI.
  azure('Azure Blob Storage', 'with the official CLI of Azure Blob Storage'),

  /// Firebase Hosting, with the `firebase` CLI.
  firebase('Firebase Hosting', 'with the official CLI of Firebase Hosting'),

  /// `trama_server` (`packages/trama_server`), through its publish API
  /// with `curl` and a publish key.
  bff(
    'trama_server',
    'to trama_server (packages/trama_server) with curl and its publish key',
  );

  const Publish(this.label, this.help);

  /// How the messages of `trama create` show it.
  final String label;

  /// How `trama create --help` describes it.
  final String help;
}

/// Where the publication script goes, relative to the root of the
/// project.
const publishScriptPath = 'scripts/trama_publish.sh';
