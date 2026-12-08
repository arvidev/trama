import '../../../domain/contract/sdk_action_specs.dart';
import '../../../domain/errors.dart';
import '../../../domain/values.dart';
import '../../ports/service.dart';
import '../../registry/definitions.dart';
import '../action_call.dart';
import '../normalize.dart';

/// `{"do": "fetch", "service": "cards", "method": "GET", "path": "/x",
/// "query": {...}, "headers": {...}, "body": ..., "as": "r"}`.
///
/// Sends a [TramaRequest] to the named service (already wrapped by its
/// middlewares, observers and `timeout`) with the cancellation of the
/// action. A 2xx answer becomes `{status, body, headers}`; any other status
/// throws `ActionException(type: 'http', data: {status, body, headers})`.
/// A service that throws an [ActionException] has it passed on; anything
/// else becomes `type: 'network'`, without the text of the failure when the
/// [ServiceSpec] is `sensitive`.
const fetchAction = ActionDefinition(
  SdkActionSpecs.fetch,
  _fetch,
  sensitiveWhen: _sensitive,
);

bool _sensitive(Map<String, Object?> args, ActionPorts ports) {
  final service = args['service'];
  return service is String && (ports.serviceSpec(service)?.sensitive ?? false);
}

Future<Object?> _fetch(ActionCall call) async {
  final name = call['service'];
  if (name is! String || name.isEmpty) {
    throw ActionException('"fetch" needs "service" with the service name');
  }
  final service = call.ports.service(name);
  if (service == null) {
    throw ActionException(
      'service "$name" is not registered in the app; register it with '
      'registry.service(ServiceSpec("$name"), ...)',
    );
  }
  final method = (call.string('method') ?? 'GET').toUpperCase();
  if (!SdkActionSpecs.methods.contains(method)) {
    throw ActionException(
      '"fetch" does not accept the method "$method"; use '
      '${SdkActionSpecs.methods.join(', ')}',
    );
  }
  final path = call.string('path') ?? '';
  final problem = SdkActionSpecs.fetchPathProblem(path);
  if (problem != null) {
    throw ActionException(
      '"fetch" needs a "path" relative to the service, as "/invoices/1"; '
      '"$path" $problem',
    );
  }
  final headers = _strings(call['headers'], 'headers');
  for (final MapEntry(:key, :value) in headers.entries) {
    final problem = SdkActionSpecs.fetchHeaderProblem(key, value);
    if (problem != null) {
      throw ActionException('the header "$key" of "fetch" $problem');
    }
  }
  final request = TramaRequest(
    method: method,
    path: path,
    query: _strings(call['query'], 'query'),
    headers: headers,
    body: call['body'],
    service: name,
    cancellation: call.cancellation,
  );
  final TramaResponse response;
  try {
    response = await service.send(request);
  } on ActionException {
    rethrow;
  } catch (error) {
    final sensitive = call.ports.serviceSpec(name)?.sensitive ?? false;
    throw ActionException(
      sensitive
          ? 'service "$name" failed on $method $path; details omitted '
                'because the service is sensitive'
          : 'service "$name" failed on $method $path: $error',
      type: 'network',
    );
  }
  final result = normalizeActionResult({
    'status': response.status,
    'body': response.body,
    'headers': response.headers,
  });
  if (!response.isSuccess) {
    throw ActionException(
      'service "$name" answered ${response.status} to $method $path',
      type: 'http',
      data: result,
    );
  }
  return result;
}

Map<String, String> _strings(Object? value, String key) {
  if (value == null) return const {};
  if (value is! Map) {
    throw ActionException('"$key" of "fetch" must be a map of texts');
  }
  return {
    for (final MapEntry(:key, :value) in value.entries)
      if (value != null) '$key': tramaString(value),
  };
}
