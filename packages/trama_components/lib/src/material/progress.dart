part of 'material_components.dart';

/// The builder of `circularProgressIndicator`, with the variant `adaptive`
/// (`CircularProgressIndicator.adaptive`, without `color`: the
/// `CupertinoActivityIndicator` on iOS and macOS).
Widget _circularProgress(TramaContext c) {
  final values = _values(c);
  if (c.variant == 'adaptive') {
    return CircularProgressIndicator.adaptive(
      value: c.number('value'),
      backgroundColor: values.color(c.value('backgroundColor')),
      strokeWidth: c.number('strokeWidth'),
      strokeAlign: c.number('strokeAlign'),
      semanticsLabel: c.string('semanticsLabel'),
      semanticsValue: c.string('semanticsValue'),
      strokeCap: _enum(c, 'strokeCap', StrokeCap.values),
      constraints: TramaStyle.constraints(c.value('constraints')),
      trackGap: c.number('trackGap'),
      padding: TramaStyle.insets(c.value('padding')),
    );
  }
  return CircularProgressIndicator(
    value: c.number('value'),
    backgroundColor: values.color(c.value('backgroundColor')),
    color: values.color(c.value('color')),
    strokeWidth: c.number('strokeWidth'),
    strokeAlign: c.number('strokeAlign'),
    semanticsLabel: c.string('semanticsLabel'),
    semanticsValue: c.string('semanticsValue'),
    strokeCap: _enum(c, 'strokeCap', StrokeCap.values),
    constraints: TramaStyle.constraints(c.value('constraints')),
    trackGap: c.number('trackGap'),
    padding: TramaStyle.insets(c.value('padding')),
  );
}

Widget _linearProgress(TramaContext c) {
  final values = _values(c);
  return LinearProgressIndicator(
    value: c.number('value'),
    backgroundColor: values.color(c.value('backgroundColor')),
    color: values.color(c.value('color')),
    minHeight: c.number('minHeight'),
    semanticsLabel: c.string('semanticsLabel'),
    semanticsValue: c.string('semanticsValue'),
    borderRadius: TramaStyle.borderRadius(c.value('borderRadius')),
    stopIndicatorColor: values.color(c.value('stopIndicatorColor')),
    stopIndicatorRadius: c.number('stopIndicatorRadius'),
    trackGap: c.number('trackGap'),
  );
}

/// The feed placeholder of `materialComponents`: a
/// `CircularProgressIndicator` while a page is on its way, the message and
/// a `TextButton` that tries again when it fails.
Widget _feedPlaceholder(BuildContext context, FeedPlaceholder placeholder) {
  if (!placeholder.failed) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: placeholder.footer
            ? const SizedBox.square(
                dimension: 24,
                child: CircularProgressIndicator(strokeWidth: 3),
              )
            : const CircularProgressIndicator(),
      ),
    );
  }
  return Padding(
    padding: const EdgeInsets.all(16),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        Text(
          placeholder.message ?? 'Something went wrong',
          textAlign: TextAlign.center,
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
        TextButton(
          onPressed: placeholder.retry,
          child: const Text('Try again'),
        ),
      ],
    ),
  );
}

/// The builder of `refreshIndicator`, with the variants `noSpinner` and
/// `adaptive` (`RefreshIndicator.adaptive`: the Cupertino spinner on iOS
/// and macOS): the spinner stays until the steps of `refresh` end, as the
/// `Future` of `onRefresh` in Flutter; its method `show` pulls it by code.
Widget _refreshIndicator(TramaContext c) {
  final key = c.keep('refresh', GlobalKey<RefreshIndicatorState>.new);
  c.expose({
    'show': (args) async {
      await key.currentState?.show(atTop: args['atTop'] != false);
      return null;
    },
  });
  Future<void> refresh() => c.dispatch('refresh');
  final triggerMode =
      _enum(c, 'triggerMode', RefreshIndicatorTriggerMode.values) ??
      RefreshIndicatorTriggerMode.onEdge;
  final elevation = c.number('elevation') ?? 2;
  final semanticsLabel = c.string('semanticsLabel');
  final semanticsValue = c.string('semanticsValue');
  final child = c.child ?? const SizedBox.shrink();
  if (c.variant == 'noSpinner') {
    final status = c.handlerWith('statusChange');
    return RefreshIndicator.noSpinner(
      key: key,
      onRefresh: refresh,
      onStatusChange: status == null ? null : (value) => status(value?.name),
      semanticsLabel: semanticsLabel,
      semanticsValue: semanticsValue,
      triggerMode: triggerMode,
      elevation: elevation,
      child: child,
    );
  }
  final values = _values(c);
  final create = c.variant == 'adaptive'
      ? RefreshIndicator.adaptive
      : RefreshIndicator.new;
  return create(
    key: key,
    displacement: c.number('displacement') ?? 40,
    edgeOffset: c.number('edgeOffset') ?? 0,
    onRefresh: refresh,
    color: values.color(c.value('color')),
    backgroundColor: values.color(c.value('backgroundColor')),
    semanticsLabel: semanticsLabel,
    semanticsValue: semanticsValue,
    strokeWidth:
        c.number('strokeWidth') ?? RefreshProgressIndicator.defaultStrokeWidth,
    triggerMode: triggerMode,
    elevation: elevation,
    child: child,
  );
}
