import 'dart:async';

final Object _invocationKey = Object();

/// Runs [body] as the action of the step [invocation]: the services and
/// navigations it starts tell [currentInvocation] in their observations.
R runInStep<R>(int invocation, R Function() body) =>
    runZoned(body, zoneValues: {_invocationKey: invocation});

/// The step whose action is running now, or `null` outside [runInStep].
int? currentInvocation() => Zone.current[_invocationKey] as int?;
