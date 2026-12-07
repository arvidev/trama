import 'package:trama/widgets.dart';

const avisar = ActionSpec(
  'app.toast',
  args: {'message': Prop(PropType.string, required: true)},
);

final catalog = TramaCatalog(actions: const [avisar]);

Action toast(Object message) => HostAction(avisar, args: {'message': message});
