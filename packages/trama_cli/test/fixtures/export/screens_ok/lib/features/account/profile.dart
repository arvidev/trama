import 'package:trama/widgets.dart';

import 'base.dart';
import 'helper.dart';

part 'profile_parts.dart';

final class ProfileScreen extends AccountScreen {
  ProfileScreen() : super('ok/account/profile');

  late final userName = state('name', 'Ana');

  @override
  Widget build() => Column(children: [title('Profile'), row(userName)]);
}
