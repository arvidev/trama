// The common Material icons of the DSL, written by hand: each constant
// holds the code point of the glyph of the same name in Flutter's `Icons`
// (MaterialIcons font of Flutter 3.50). test/icons_test.dart in
// trama_components compares every constant with Flutter's.
// ignore_for_file: constant_identifier_names

import 'package:trama_core/widgets.dart';

/// The most used Material icons, with the names of Flutter's `Icons`, as
/// [IconData] of the DSL: `Icon(Icons.search)` writes
/// `{"type": "icon", "icon": {"codePoint": 58727, "fontFamily":
/// "MaterialIcons"}}`.
///
/// Any other glyph of the MaterialIcons font (or of a font the app ships)
/// is written with the constructor of Flutter, with the code point of
/// Flutter's `Icons`:
///
/// ```dart
/// Icon(IconData(0xe5d5, fontFamily: 'MaterialIcons'))
/// ```
///
/// The app builds Flutter's `IconData` from the code point, so it ships the
/// whole font: it builds with `flutter build --no-tree-shake-icons`.
abstract final class Icons {
  // Navigation.

  /// The `home` icon of Material.
  static const home = IconData(0xe318, fontFamily: 'MaterialIcons');

  /// The `menu` icon of Material.
  static const menu = IconData(0xe3dc, fontFamily: 'MaterialIcons');

  /// The `apps` icon of Material.
  static const apps = IconData(0xe08f, fontFamily: 'MaterialIcons');

  /// The `arrow_back` icon of Material.
  static const arrow_back = IconData(
    0xe092,
    fontFamily: 'MaterialIcons',
    matchTextDirection: true,
  );

  /// The `arrow_forward` icon of Material.
  static const arrow_forward = IconData(
    0xe09b,
    fontFamily: 'MaterialIcons',
    matchTextDirection: true,
  );

  /// The `arrow_upward` icon of Material.
  static const arrow_upward = IconData(0xe0a0, fontFamily: 'MaterialIcons');

  /// The `arrow_downward` icon of Material.
  static const arrow_downward = IconData(0xe097, fontFamily: 'MaterialIcons');

  /// The `arrow_back_ios` icon of Material.
  static const arrow_back_ios = IconData(
    0xe093,
    fontFamily: 'MaterialIcons',
    matchTextDirection: true,
  );

  /// The `arrow_forward_ios` icon of Material.
  static const arrow_forward_ios = IconData(
    0xe09c,
    fontFamily: 'MaterialIcons',
    matchTextDirection: true,
  );

  /// The `chevron_left` icon of Material.
  static const chevron_left = IconData(
    0xe15e,
    fontFamily: 'MaterialIcons',
    matchTextDirection: true,
  );

  /// The `chevron_right` icon of Material.
  static const chevron_right = IconData(
    0xe15f,
    fontFamily: 'MaterialIcons',
    matchTextDirection: true,
  );

  /// The `expand_more` icon of Material.
  static const expand_more = IconData(0xe246, fontFamily: 'MaterialIcons');

  /// The `expand_less` icon of Material.
  static const expand_less = IconData(0xe245, fontFamily: 'MaterialIcons');

  /// The `arrow_drop_down` icon of Material.
  static const arrow_drop_down = IconData(0xe098, fontFamily: 'MaterialIcons');

  /// The `arrow_drop_up` icon of Material.
  static const arrow_drop_up = IconData(0xe09a, fontFamily: 'MaterialIcons');

  /// The `close` icon of Material.
  static const close = IconData(0xe16a, fontFamily: 'MaterialIcons');

  /// The `more_vert` icon of Material.
  static const more_vert = IconData(0xe404, fontFamily: 'MaterialIcons');

  /// The `more_horiz` icon of Material.
  static const more_horiz = IconData(0xe402, fontFamily: 'MaterialIcons');

  /// The `refresh` icon of Material.
  static const refresh = IconData(0xe514, fontFamily: 'MaterialIcons');

  /// The `fullscreen` icon of Material.
  static const fullscreen = IconData(0xe2cb, fontFamily: 'MaterialIcons');

  /// The `open_in_new` icon of Material.
  static const open_in_new = IconData(
    0xe45c,
    fontFamily: 'MaterialIcons',
    matchTextDirection: true,
  );

  // Actions.

  /// The `add` icon of Material.
  static const add = IconData(0xe047, fontFamily: 'MaterialIcons');

  /// The `add_circle` icon of Material.
  static const add_circle = IconData(0xe04f, fontFamily: 'MaterialIcons');

  /// The `add_circle_outline` icon of Material.
  static const add_circle_outline = IconData(
    0xe050,
    fontFamily: 'MaterialIcons',
  );

  /// The `remove` icon of Material.
  static const remove = IconData(0xe516, fontFamily: 'MaterialIcons');

  /// The `remove_circle_outline` icon of Material.
  static const remove_circle_outline = IconData(
    0xe518,
    fontFamily: 'MaterialIcons',
  );

  /// The `delete` icon of Material.
  static const delete = IconData(0xe1b9, fontFamily: 'MaterialIcons');

  /// The `delete_outline` icon of Material.
  static const delete_outline = IconData(0xe1bb, fontFamily: 'MaterialIcons');

  /// The `edit` icon of Material.
  static const edit = IconData(0xe21a, fontFamily: 'MaterialIcons');

  /// The `check` icon of Material.
  static const check = IconData(0xe156, fontFamily: 'MaterialIcons');

  /// The `check_circle` icon of Material.
  static const check_circle = IconData(0xe159, fontFamily: 'MaterialIcons');

  /// The `check_circle_outline` icon of Material.
  static const check_circle_outline = IconData(
    0xe15a,
    fontFamily: 'MaterialIcons',
  );

  /// The `done` icon of Material.
  static const done = IconData(0xe1f6, fontFamily: 'MaterialIcons');

  /// The `done_all` icon of Material.
  static const done_all = IconData(0xe1f7, fontFamily: 'MaterialIcons');

  /// The `clear` icon of Material.
  static const clear = IconData(0xe168, fontFamily: 'MaterialIcons');

  /// The `search` icon of Material.
  static const search = IconData(0xe567, fontFamily: 'MaterialIcons');

  /// The `settings` icon of Material.
  static const settings = IconData(0xe57f, fontFamily: 'MaterialIcons');

  /// The `favorite` icon of Material.
  static const favorite = IconData(0xe25b, fontFamily: 'MaterialIcons');

  /// The `favorite_border` icon of Material.
  static const favorite_border = IconData(0xe25c, fontFamily: 'MaterialIcons');

  /// The `star` icon of Material.
  static const star = IconData(0xe5f9, fontFamily: 'MaterialIcons');

  /// The `star_border` icon of Material.
  static const star_border = IconData(0xe5fa, fontFamily: 'MaterialIcons');

  /// The `share` icon of Material.
  static const share = IconData(0xe593, fontFamily: 'MaterialIcons');

  /// The `send` icon of Material.
  static const send = IconData(
    0xe571,
    fontFamily: 'MaterialIcons',
    matchTextDirection: true,
  );

  /// The `save` icon of Material.
  static const save = IconData(0xe550, fontFamily: 'MaterialIcons');

  /// The `download` icon of Material.
  static const download = IconData(0xe201, fontFamily: 'MaterialIcons');

  /// The `upload` icon of Material.
  static const upload = IconData(0xe695, fontFamily: 'MaterialIcons');

  /// The `logout` icon of Material.
  static const logout = IconData(0xe3b3, fontFamily: 'MaterialIcons');

  /// The `login` icon of Material.
  static const login = IconData(0xe3b2, fontFamily: 'MaterialIcons');

  /// The `sync` icon of Material.
  static const sync = IconData(0xe62f, fontFamily: 'MaterialIcons');

  /// The `filter_list` icon of Material.
  static const filter_list = IconData(0xe280, fontFamily: 'MaterialIcons');

  /// The `sort` icon of Material.
  static const sort = IconData(
    0xe5d2,
    fontFamily: 'MaterialIcons',
    matchTextDirection: true,
  );

  /// The `tune` icon of Material.
  static const tune = IconData(0xe683, fontFamily: 'MaterialIcons');

  /// The `visibility` icon of Material.
  static const visibility = IconData(0xe6bd, fontFamily: 'MaterialIcons');

  /// The `visibility_off` icon of Material.
  static const visibility_off = IconData(0xe6be, fontFamily: 'MaterialIcons');

  /// The `lock` icon of Material.
  static const lock = IconData(0xe3ae, fontFamily: 'MaterialIcons');

  /// The `lock_open` icon of Material.
  static const lock_open = IconData(0xe3b0, fontFamily: 'MaterialIcons');

  /// The `info` icon of Material.
  static const info = IconData(0xe33c, fontFamily: 'MaterialIcons');

  /// The `info_outline` icon of Material.
  static const info_outline = IconData(0xe33d, fontFamily: 'MaterialIcons');

  /// The `help` icon of Material.
  static const help = IconData(
    0xe309,
    fontFamily: 'MaterialIcons',
    matchTextDirection: true,
  );

  /// The `help_outline` icon of Material.
  static const help_outline = IconData(
    0xe30b,
    fontFamily: 'MaterialIcons',
    matchTextDirection: true,
  );

  /// The `bookmark` icon of Material.
  static const bookmark = IconData(0xe0f1, fontFamily: 'MaterialIcons');

  /// The `bookmark_border` icon of Material.
  static const bookmark_border = IconData(0xe0f4, fontFamily: 'MaterialIcons');

  /// The `history` icon of Material.
  static const history = IconData(0xe314, fontFamily: 'MaterialIcons');

  /// The `schedule` icon of Material.
  static const schedule = IconData(0xe556, fontFamily: 'MaterialIcons');

  /// The `today` icon of Material.
  static const today = IconData(0xe66a, fontFamily: 'MaterialIcons');

  /// The `calendar_today` icon of Material.
  static const calendar_today = IconData(0xe122, fontFamily: 'MaterialIcons');

  /// The `calendar_month` icon of Material.
  static const calendar_month = IconData(0xf06bb, fontFamily: 'MaterialIcons');

  /// The `event` icon of Material.
  static const event = IconData(0xe23e, fontFamily: 'MaterialIcons');

  /// The `alarm` icon of Material.
  static const alarm = IconData(0xe072, fontFamily: 'MaterialIcons');

  /// The `print` icon of Material.
  static const print = IconData(0xe4ea, fontFamily: 'MaterialIcons');

  /// The `content_copy` icon of Material.
  static const content_copy = IconData(0xe190, fontFamily: 'MaterialIcons');

  /// The `content_paste` icon of Material.
  static const content_paste = IconData(0xe192, fontFamily: 'MaterialIcons');

  /// The `undo` icon of Material.
  static const undo = IconData(
    0xe68c,
    fontFamily: 'MaterialIcons',
    matchTextDirection: true,
  );

  /// The `redo` icon of Material.
  static const redo = IconData(
    0xe512,
    fontFamily: 'MaterialIcons',
    matchTextDirection: true,
  );

  /// The `link` icon of Material.
  static const link = IconData(0xe380, fontFamily: 'MaterialIcons');

  /// The `attach_file` icon of Material.
  static const attach_file = IconData(0xe0b1, fontFamily: 'MaterialIcons');

  /// The `swap_horiz` icon of Material.
  static const swap_horiz = IconData(0xe625, fontFamily: 'MaterialIcons');

  /// The `thumb_up` icon of Material.
  static const thumb_up = IconData(0xe65b, fontFamily: 'MaterialIcons');

  /// The `thumb_down` icon of Material.
  static const thumb_down = IconData(0xe658, fontFamily: 'MaterialIcons');

  /// The `language` icon of Material.
  static const language = IconData(0xe366, fontFamily: 'MaterialIcons');

  /// The `qr_code` icon of Material.
  static const qr_code = IconData(0xe4f5, fontFamily: 'MaterialIcons');

  /// The `qr_code_scanner` icon of Material.
  static const qr_code_scanner = IconData(0xe4f7, fontFamily: 'MaterialIcons');

  // Communication.

  /// The `mail` icon of Material.
  static const mail = IconData(0xe3c3, fontFamily: 'MaterialIcons');

  /// The `inbox` icon of Material.
  static const inbox = IconData(0xe33a, fontFamily: 'MaterialIcons');

  /// The `chat` icon of Material.
  static const chat = IconData(0xe153, fontFamily: 'MaterialIcons');

  /// The `chat_bubble` icon of Material.
  static const chat_bubble = IconData(0xe154, fontFamily: 'MaterialIcons');

  /// The `phone` icon of Material.
  static const phone = IconData(0xe4a2, fontFamily: 'MaterialIcons');

  /// The `notifications` icon of Material.
  static const notifications = IconData(0xe44f, fontFamily: 'MaterialIcons');

  /// The `notifications_none` icon of Material.
  static const notifications_none = IconData(
    0xe451,
    fontFamily: 'MaterialIcons',
  );

  /// The `notifications_off` icon of Material.
  static const notifications_off = IconData(
    0xe452,
    fontFamily: 'MaterialIcons',
  );

  // Status.

  /// The `error` icon of Material.
  static const error = IconData(0xe237, fontFamily: 'MaterialIcons');

  /// The `error_outline` icon of Material.
  static const error_outline = IconData(0xe238, fontFamily: 'MaterialIcons');

  /// The `warning` icon of Material.
  static const warning = IconData(0xe6cb, fontFamily: 'MaterialIcons');

  /// The `block` icon of Material.
  static const block = IconData(0xe0e1, fontFamily: 'MaterialIcons');

  /// The `cancel` icon of Material.
  static const cancel = IconData(0xe139, fontFamily: 'MaterialIcons');

  /// The `check_box` icon of Material.
  static const check_box = IconData(0xe157, fontFamily: 'MaterialIcons');

  /// The `check_box_outline_blank` icon of Material.
  static const check_box_outline_blank = IconData(
    0xe158,
    fontFamily: 'MaterialIcons',
  );

  /// The `wifi` icon of Material.
  static const wifi = IconData(0xe6e7, fontFamily: 'MaterialIcons');

  /// The `cloud` icon of Material.
  static const cloud = IconData(0xe16f, fontFamily: 'MaterialIcons');

  /// The `cloud_off` icon of Material.
  static const cloud_off = IconData(0xe173, fontFamily: 'MaterialIcons');

  /// The `pending` icon of Material.
  static const pending = IconData(0xe484, fontFamily: 'MaterialIcons');

  /// The `verified` icon of Material.
  static const verified = IconData(0xe699, fontFamily: 'MaterialIcons');

  /// The `flag` icon of Material.
  static const flag = IconData(0xe28e, fontFamily: 'MaterialIcons');

  // Commerce.

  /// The `shopping_cart` icon of Material.
  static const shopping_cart = IconData(0xe59c, fontFamily: 'MaterialIcons');

  /// The `shopping_bag` icon of Material.
  static const shopping_bag = IconData(0xe59a, fontFamily: 'MaterialIcons');

  /// The `add_shopping_cart` icon of Material.
  static const add_shopping_cart = IconData(
    0xe05a,
    fontFamily: 'MaterialIcons',
  );

  /// The `store` icon of Material.
  static const store = IconData(0xe60a, fontFamily: 'MaterialIcons');

  /// The `storefront` icon of Material.
  static const storefront = IconData(0xe60c, fontFamily: 'MaterialIcons');

  /// The `payment` icon of Material.
  static const payment = IconData(0xe481, fontFamily: 'MaterialIcons');

  /// The `credit_card` icon of Material.
  static const credit_card = IconData(0xe19f, fontFamily: 'MaterialIcons');

  /// The `receipt` icon of Material.
  static const receipt = IconData(0xe50c, fontFamily: 'MaterialIcons');

  /// The `receipt_long` icon of Material.
  static const receipt_long = IconData(0xe50d, fontFamily: 'MaterialIcons');

  /// The `local_offer` icon of Material.
  static const local_offer = IconData(0xe39c, fontFamily: 'MaterialIcons');

  /// The `discount` icon of Material.
  static const discount = IconData(0xf06bd, fontFamily: 'MaterialIcons');

  /// The `attach_money` icon of Material.
  static const attach_money = IconData(0xe0b2, fontFamily: 'MaterialIcons');

  /// The `account_balance_wallet` icon of Material.
  static const account_balance_wallet = IconData(
    0xe041,
    fontFamily: 'MaterialIcons',
  );

  /// The `local_shipping` icon of Material.
  static const local_shipping = IconData(0xe3a6, fontFamily: 'MaterialIcons');

  /// The `inventory` icon of Material.
  static const inventory = IconData(0xe349, fontFamily: 'MaterialIcons');

  /// The `card_giftcard` icon of Material.
  static const card_giftcard = IconData(0xe13e, fontFamily: 'MaterialIcons');

  /// The `trending_up` icon of Material.
  static const trending_up = IconData(
    0xe67f,
    fontFamily: 'MaterialIcons',
    matchTextDirection: true,
  );

  // Media.

  /// The `play_arrow` icon of Material.
  static const play_arrow = IconData(0xe4cb, fontFamily: 'MaterialIcons');

  /// The `pause` icon of Material.
  static const pause = IconData(0xe47c, fontFamily: 'MaterialIcons');

  /// The `stop` icon of Material.
  static const stop = IconData(0xe606, fontFamily: 'MaterialIcons');

  /// The `skip_next` icon of Material.
  static const skip_next = IconData(0xe5bd, fontFamily: 'MaterialIcons');

  /// The `skip_previous` icon of Material.
  static const skip_previous = IconData(0xe5be, fontFamily: 'MaterialIcons');

  /// The `replay` icon of Material.
  static const replay = IconData(0xe523, fontFamily: 'MaterialIcons');

  /// The `volume_up` icon of Material.
  static const volume_up = IconData(0xe6c5, fontFamily: 'MaterialIcons');

  /// The `music_note` icon of Material.
  static const music_note = IconData(0xe415, fontFamily: 'MaterialIcons');

  /// The `photo_camera` icon of Material.
  static const photo_camera = IconData(0xe4b6, fontFamily: 'MaterialIcons');

  /// The `image` icon of Material.
  static const image = IconData(0xe332, fontFamily: 'MaterialIcons');

  /// The `photo_library` icon of Material.
  static const photo_library = IconData(0xe4ba, fontFamily: 'MaterialIcons');

  /// The `mic` icon of Material.
  static const mic = IconData(0xe3e1, fontFamily: 'MaterialIcons');

  /// The `videocam` icon of Material.
  static const videocam = IconData(0xe6a8, fontFamily: 'MaterialIcons');

  // Places and time.

  /// The `location_on` icon of Material.
  static const location_on = IconData(0xe3ab, fontFamily: 'MaterialIcons');

  /// The `place` icon of Material.
  static const place = IconData(0xe4c9, fontFamily: 'MaterialIcons');

  /// The `map` icon of Material.
  static const map = IconData(0xe3c8, fontFamily: 'MaterialIcons');

  /// The `directions` icon of Material.
  static const directions = IconData(0xe1d1, fontFamily: 'MaterialIcons');

  /// The `access_time` icon of Material.
  static const access_time = IconData(0xe03a, fontFamily: 'MaterialIcons');

  // Account.

  /// The `person` icon of Material.
  static const person = IconData(0xe491, fontFamily: 'MaterialIcons');

  /// The `person_outline` icon of Material.
  static const person_outline = IconData(0xe497, fontFamily: 'MaterialIcons');

  /// The `person_add` icon of Material.
  static const person_add = IconData(0xe492, fontFamily: 'MaterialIcons');

  /// The `people` icon of Material.
  static const people = IconData(0xe486, fontFamily: 'MaterialIcons');

  /// The `group` icon of Material.
  static const group = IconData(0xe2eb, fontFamily: 'MaterialIcons');

  /// The `account_circle` icon of Material.
  static const account_circle = IconData(0xe043, fontFamily: 'MaterialIcons');

  /// The `face` icon of Material.
  static const face = IconData(0xe252, fontFamily: 'MaterialIcons');

  /// The `badge` icon of Material.
  static const badge = IconData(0xe0c8, fontFamily: 'MaterialIcons');

  /// The `key` icon of Material.
  static const key = IconData(0xf052b, fontFamily: 'MaterialIcons');

  /// The `fingerprint` icon of Material.
  static const fingerprint = IconData(0xe287, fontFamily: 'MaterialIcons');

  /// The `security` icon of Material.
  static const security = IconData(0xe569, fontFamily: 'MaterialIcons');

  // Content.

  /// The `dashboard` icon of Material.
  static const dashboard = IconData(0xe1b1, fontFamily: 'MaterialIcons');

  /// The `list` icon of Material.
  static const list = IconData(
    0xe384,
    fontFamily: 'MaterialIcons',
    matchTextDirection: true,
  );

  /// The `grid_view` icon of Material.
  static const grid_view = IconData(0xe2ea, fontFamily: 'MaterialIcons');

  /// The `category` icon of Material.
  static const category = IconData(0xe148, fontFamily: 'MaterialIcons');

  /// The `label` icon of Material.
  static const label = IconData(
    0xe360,
    fontFamily: 'MaterialIcons',
    matchTextDirection: true,
  );
}
