// Every constant of the hand-written `Icons` of the DSL
// (packages/trama/lib/src/icons.dart) must be the glyph of the constant of
// the same name of Flutter's `Icons`: same code point, font family and
// mirroring. The list below names each pair; the test reads the source of
// the DSL to fail when a constant is added without its pair here.

import 'dart:io';

// The source of truth is the `Icons` of the Flutter SDK
// (packages/flutter/lib/src/material/icons.dart); the one of material_ui,
// which the apps use, must agree with it.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' as mui;
import 'package:trama/widgets.dart' as t;

/// Each constant of the DSL with the constants of Flutter and of material_ui
/// of the same name.
final _pairs = <String, (t.IconData, IconData, mui.IconData)>{
  'home': (t.Icons.home, Icons.home, mui.Icons.home),
  'menu': (t.Icons.menu, Icons.menu, mui.Icons.menu),
  'apps': (t.Icons.apps, Icons.apps, mui.Icons.apps),
  'arrow_back': (t.Icons.arrow_back, Icons.arrow_back, mui.Icons.arrow_back),
  'arrow_forward': (
    t.Icons.arrow_forward,
    Icons.arrow_forward,
    mui.Icons.arrow_forward,
  ),
  'arrow_upward': (
    t.Icons.arrow_upward,
    Icons.arrow_upward,
    mui.Icons.arrow_upward,
  ),
  'arrow_downward': (
    t.Icons.arrow_downward,
    Icons.arrow_downward,
    mui.Icons.arrow_downward,
  ),
  'arrow_back_ios': (
    t.Icons.arrow_back_ios,
    Icons.arrow_back_ios,
    mui.Icons.arrow_back_ios,
  ),
  'arrow_forward_ios': (
    t.Icons.arrow_forward_ios,
    Icons.arrow_forward_ios,
    mui.Icons.arrow_forward_ios,
  ),
  'chevron_left': (
    t.Icons.chevron_left,
    Icons.chevron_left,
    mui.Icons.chevron_left,
  ),
  'chevron_right': (
    t.Icons.chevron_right,
    Icons.chevron_right,
    mui.Icons.chevron_right,
  ),
  'expand_more': (
    t.Icons.expand_more,
    Icons.expand_more,
    mui.Icons.expand_more,
  ),
  'expand_less': (
    t.Icons.expand_less,
    Icons.expand_less,
    mui.Icons.expand_less,
  ),
  'arrow_drop_down': (
    t.Icons.arrow_drop_down,
    Icons.arrow_drop_down,
    mui.Icons.arrow_drop_down,
  ),
  'arrow_drop_up': (
    t.Icons.arrow_drop_up,
    Icons.arrow_drop_up,
    mui.Icons.arrow_drop_up,
  ),
  'close': (t.Icons.close, Icons.close, mui.Icons.close),
  'more_vert': (t.Icons.more_vert, Icons.more_vert, mui.Icons.more_vert),
  'more_horiz': (t.Icons.more_horiz, Icons.more_horiz, mui.Icons.more_horiz),
  'refresh': (t.Icons.refresh, Icons.refresh, mui.Icons.refresh),
  'fullscreen': (t.Icons.fullscreen, Icons.fullscreen, mui.Icons.fullscreen),
  'open_in_new': (
    t.Icons.open_in_new,
    Icons.open_in_new,
    mui.Icons.open_in_new,
  ),
  'add': (t.Icons.add, Icons.add, mui.Icons.add),
  'add_circle': (t.Icons.add_circle, Icons.add_circle, mui.Icons.add_circle),
  'add_circle_outline': (
    t.Icons.add_circle_outline,
    Icons.add_circle_outline,
    mui.Icons.add_circle_outline,
  ),
  'remove': (t.Icons.remove, Icons.remove, mui.Icons.remove),
  'remove_circle_outline': (
    t.Icons.remove_circle_outline,
    Icons.remove_circle_outline,
    mui.Icons.remove_circle_outline,
  ),
  'delete': (t.Icons.delete, Icons.delete, mui.Icons.delete),
  'delete_outline': (
    t.Icons.delete_outline,
    Icons.delete_outline,
    mui.Icons.delete_outline,
  ),
  'edit': (t.Icons.edit, Icons.edit, mui.Icons.edit),
  'check': (t.Icons.check, Icons.check, mui.Icons.check),
  'check_circle': (
    t.Icons.check_circle,
    Icons.check_circle,
    mui.Icons.check_circle,
  ),
  'check_circle_outline': (
    t.Icons.check_circle_outline,
    Icons.check_circle_outline,
    mui.Icons.check_circle_outline,
  ),
  'done': (t.Icons.done, Icons.done, mui.Icons.done),
  'done_all': (t.Icons.done_all, Icons.done_all, mui.Icons.done_all),
  'clear': (t.Icons.clear, Icons.clear, mui.Icons.clear),
  'search': (t.Icons.search, Icons.search, mui.Icons.search),
  'settings': (t.Icons.settings, Icons.settings, mui.Icons.settings),
  'favorite': (t.Icons.favorite, Icons.favorite, mui.Icons.favorite),
  'favorite_border': (
    t.Icons.favorite_border,
    Icons.favorite_border,
    mui.Icons.favorite_border,
  ),
  'star': (t.Icons.star, Icons.star, mui.Icons.star),
  'star_border': (
    t.Icons.star_border,
    Icons.star_border,
    mui.Icons.star_border,
  ),
  'share': (t.Icons.share, Icons.share, mui.Icons.share),
  'send': (t.Icons.send, Icons.send, mui.Icons.send),
  'save': (t.Icons.save, Icons.save, mui.Icons.save),
  'download': (t.Icons.download, Icons.download, mui.Icons.download),
  'upload': (t.Icons.upload, Icons.upload, mui.Icons.upload),
  'logout': (t.Icons.logout, Icons.logout, mui.Icons.logout),
  'login': (t.Icons.login, Icons.login, mui.Icons.login),
  'sync': (t.Icons.sync, Icons.sync, mui.Icons.sync),
  'filter_list': (
    t.Icons.filter_list,
    Icons.filter_list,
    mui.Icons.filter_list,
  ),
  'sort': (t.Icons.sort, Icons.sort, mui.Icons.sort),
  'tune': (t.Icons.tune, Icons.tune, mui.Icons.tune),
  'visibility': (t.Icons.visibility, Icons.visibility, mui.Icons.visibility),
  'visibility_off': (
    t.Icons.visibility_off,
    Icons.visibility_off,
    mui.Icons.visibility_off,
  ),
  'lock': (t.Icons.lock, Icons.lock, mui.Icons.lock),
  'lock_open': (t.Icons.lock_open, Icons.lock_open, mui.Icons.lock_open),
  'info': (t.Icons.info, Icons.info, mui.Icons.info),
  'info_outline': (
    t.Icons.info_outline,
    Icons.info_outline,
    mui.Icons.info_outline,
  ),
  'help': (t.Icons.help, Icons.help, mui.Icons.help),
  'help_outline': (
    t.Icons.help_outline,
    Icons.help_outline,
    mui.Icons.help_outline,
  ),
  'bookmark': (t.Icons.bookmark, Icons.bookmark, mui.Icons.bookmark),
  'bookmark_border': (
    t.Icons.bookmark_border,
    Icons.bookmark_border,
    mui.Icons.bookmark_border,
  ),
  'history': (t.Icons.history, Icons.history, mui.Icons.history),
  'schedule': (t.Icons.schedule, Icons.schedule, mui.Icons.schedule),
  'today': (t.Icons.today, Icons.today, mui.Icons.today),
  'calendar_today': (
    t.Icons.calendar_today,
    Icons.calendar_today,
    mui.Icons.calendar_today,
  ),
  'calendar_month': (
    t.Icons.calendar_month,
    Icons.calendar_month,
    mui.Icons.calendar_month,
  ),
  'event': (t.Icons.event, Icons.event, mui.Icons.event),
  'alarm': (t.Icons.alarm, Icons.alarm, mui.Icons.alarm),
  'print': (t.Icons.print, Icons.print, mui.Icons.print),
  'content_copy': (
    t.Icons.content_copy,
    Icons.content_copy,
    mui.Icons.content_copy,
  ),
  'content_paste': (
    t.Icons.content_paste,
    Icons.content_paste,
    mui.Icons.content_paste,
  ),
  'undo': (t.Icons.undo, Icons.undo, mui.Icons.undo),
  'redo': (t.Icons.redo, Icons.redo, mui.Icons.redo),
  'link': (t.Icons.link, Icons.link, mui.Icons.link),
  'attach_file': (
    t.Icons.attach_file,
    Icons.attach_file,
    mui.Icons.attach_file,
  ),
  'swap_horiz': (t.Icons.swap_horiz, Icons.swap_horiz, mui.Icons.swap_horiz),
  'thumb_up': (t.Icons.thumb_up, Icons.thumb_up, mui.Icons.thumb_up),
  'thumb_down': (t.Icons.thumb_down, Icons.thumb_down, mui.Icons.thumb_down),
  'language': (t.Icons.language, Icons.language, mui.Icons.language),
  'qr_code': (t.Icons.qr_code, Icons.qr_code, mui.Icons.qr_code),
  'qr_code_scanner': (
    t.Icons.qr_code_scanner,
    Icons.qr_code_scanner,
    mui.Icons.qr_code_scanner,
  ),
  'mail': (t.Icons.mail, Icons.mail, mui.Icons.mail),
  'inbox': (t.Icons.inbox, Icons.inbox, mui.Icons.inbox),
  'chat': (t.Icons.chat, Icons.chat, mui.Icons.chat),
  'chat_bubble': (
    t.Icons.chat_bubble,
    Icons.chat_bubble,
    mui.Icons.chat_bubble,
  ),
  'phone': (t.Icons.phone, Icons.phone, mui.Icons.phone),
  'notifications': (
    t.Icons.notifications,
    Icons.notifications,
    mui.Icons.notifications,
  ),
  'notifications_none': (
    t.Icons.notifications_none,
    Icons.notifications_none,
    mui.Icons.notifications_none,
  ),
  'notifications_off': (
    t.Icons.notifications_off,
    Icons.notifications_off,
    mui.Icons.notifications_off,
  ),
  'error': (t.Icons.error, Icons.error, mui.Icons.error),
  'error_outline': (
    t.Icons.error_outline,
    Icons.error_outline,
    mui.Icons.error_outline,
  ),
  'warning': (t.Icons.warning, Icons.warning, mui.Icons.warning),
  'block': (t.Icons.block, Icons.block, mui.Icons.block),
  'cancel': (t.Icons.cancel, Icons.cancel, mui.Icons.cancel),
  'check_box': (t.Icons.check_box, Icons.check_box, mui.Icons.check_box),
  'check_box_outline_blank': (
    t.Icons.check_box_outline_blank,
    Icons.check_box_outline_blank,
    mui.Icons.check_box_outline_blank,
  ),
  'wifi': (t.Icons.wifi, Icons.wifi, mui.Icons.wifi),
  'cloud': (t.Icons.cloud, Icons.cloud, mui.Icons.cloud),
  'cloud_off': (t.Icons.cloud_off, Icons.cloud_off, mui.Icons.cloud_off),
  'pending': (t.Icons.pending, Icons.pending, mui.Icons.pending),
  'verified': (t.Icons.verified, Icons.verified, mui.Icons.verified),
  'flag': (t.Icons.flag, Icons.flag, mui.Icons.flag),
  'shopping_cart': (
    t.Icons.shopping_cart,
    Icons.shopping_cart,
    mui.Icons.shopping_cart,
  ),
  'shopping_bag': (
    t.Icons.shopping_bag,
    Icons.shopping_bag,
    mui.Icons.shopping_bag,
  ),
  'add_shopping_cart': (
    t.Icons.add_shopping_cart,
    Icons.add_shopping_cart,
    mui.Icons.add_shopping_cart,
  ),
  'store': (t.Icons.store, Icons.store, mui.Icons.store),
  'storefront': (t.Icons.storefront, Icons.storefront, mui.Icons.storefront),
  'payment': (t.Icons.payment, Icons.payment, mui.Icons.payment),
  'credit_card': (
    t.Icons.credit_card,
    Icons.credit_card,
    mui.Icons.credit_card,
  ),
  'receipt': (t.Icons.receipt, Icons.receipt, mui.Icons.receipt),
  'receipt_long': (
    t.Icons.receipt_long,
    Icons.receipt_long,
    mui.Icons.receipt_long,
  ),
  'local_offer': (
    t.Icons.local_offer,
    Icons.local_offer,
    mui.Icons.local_offer,
  ),
  'discount': (t.Icons.discount, Icons.discount, mui.Icons.discount),
  'attach_money': (
    t.Icons.attach_money,
    Icons.attach_money,
    mui.Icons.attach_money,
  ),
  'account_balance_wallet': (
    t.Icons.account_balance_wallet,
    Icons.account_balance_wallet,
    mui.Icons.account_balance_wallet,
  ),
  'local_shipping': (
    t.Icons.local_shipping,
    Icons.local_shipping,
    mui.Icons.local_shipping,
  ),
  'inventory': (t.Icons.inventory, Icons.inventory, mui.Icons.inventory),
  'card_giftcard': (
    t.Icons.card_giftcard,
    Icons.card_giftcard,
    mui.Icons.card_giftcard,
  ),
  'trending_up': (
    t.Icons.trending_up,
    Icons.trending_up,
    mui.Icons.trending_up,
  ),
  'play_arrow': (t.Icons.play_arrow, Icons.play_arrow, mui.Icons.play_arrow),
  'pause': (t.Icons.pause, Icons.pause, mui.Icons.pause),
  'stop': (t.Icons.stop, Icons.stop, mui.Icons.stop),
  'skip_next': (t.Icons.skip_next, Icons.skip_next, mui.Icons.skip_next),
  'skip_previous': (
    t.Icons.skip_previous,
    Icons.skip_previous,
    mui.Icons.skip_previous,
  ),
  'replay': (t.Icons.replay, Icons.replay, mui.Icons.replay),
  'volume_up': (t.Icons.volume_up, Icons.volume_up, mui.Icons.volume_up),
  'music_note': (t.Icons.music_note, Icons.music_note, mui.Icons.music_note),
  'photo_camera': (
    t.Icons.photo_camera,
    Icons.photo_camera,
    mui.Icons.photo_camera,
  ),
  'image': (t.Icons.image, Icons.image, mui.Icons.image),
  'photo_library': (
    t.Icons.photo_library,
    Icons.photo_library,
    mui.Icons.photo_library,
  ),
  'mic': (t.Icons.mic, Icons.mic, mui.Icons.mic),
  'videocam': (t.Icons.videocam, Icons.videocam, mui.Icons.videocam),
  'location_on': (
    t.Icons.location_on,
    Icons.location_on,
    mui.Icons.location_on,
  ),
  'place': (t.Icons.place, Icons.place, mui.Icons.place),
  'map': (t.Icons.map, Icons.map, mui.Icons.map),
  'directions': (t.Icons.directions, Icons.directions, mui.Icons.directions),
  'access_time': (
    t.Icons.access_time,
    Icons.access_time,
    mui.Icons.access_time,
  ),
  'person': (t.Icons.person, Icons.person, mui.Icons.person),
  'person_outline': (
    t.Icons.person_outline,
    Icons.person_outline,
    mui.Icons.person_outline,
  ),
  'person_add': (t.Icons.person_add, Icons.person_add, mui.Icons.person_add),
  'people': (t.Icons.people, Icons.people, mui.Icons.people),
  'group': (t.Icons.group, Icons.group, mui.Icons.group),
  'account_circle': (
    t.Icons.account_circle,
    Icons.account_circle,
    mui.Icons.account_circle,
  ),
  'face': (t.Icons.face, Icons.face, mui.Icons.face),
  'badge': (t.Icons.badge, Icons.badge, mui.Icons.badge),
  'key': (t.Icons.key, Icons.key, mui.Icons.key),
  'fingerprint': (
    t.Icons.fingerprint,
    Icons.fingerprint,
    mui.Icons.fingerprint,
  ),
  'security': (t.Icons.security, Icons.security, mui.Icons.security),
  'dashboard': (t.Icons.dashboard, Icons.dashboard, mui.Icons.dashboard),
  'list': (t.Icons.list, Icons.list, mui.Icons.list),
  'grid_view': (t.Icons.grid_view, Icons.grid_view, mui.Icons.grid_view),
  'category': (t.Icons.category, Icons.category, mui.Icons.category),
  'label': (t.Icons.label, Icons.label, mui.Icons.label),
};

void main() {
  test('every constant of the DSL Icons is in the list of this test', () {
    final source = File('../trama/lib/src/icons.dart').readAsStringSync();
    final names = {
      for (final match in RegExp(
        r'static const (\w+) = IconData\(',
      ).allMatches(source))
        match.group(1)!,
    };
    expect(names, hasLength(_pairs.length));
    expect(names, unorderedEquals(_pairs.keys));
  });

  for (final MapEntry(key: name, value: (dsl, flutter, material))
      in _pairs.entries) {
    test('Icons.$name is the glyph of Flutter', () {
      expect(material, flutter, reason: 'material_ui and Flutter agree');
      expect(dsl.codePoint, flutter.codePoint, reason: 'codePoint');
      expect(dsl.fontFamily, flutter.fontFamily, reason: 'fontFamily');
      expect(dsl.fontPackage, flutter.fontPackage, reason: 'fontPackage');
      expect(
        dsl.matchTextDirection,
        flutter.matchTextDirection,
        reason: 'matchTextDirection',
      );
    });
  }

  test('the DSL writes the icon as Flutter builds it back', () {
    expect(const t.Icon(t.Icons.arrow_back).toJson(), {
      'type': 'icon',
      'icon': {
        'codePoint': Icons.arrow_back.codePoint,
        'fontFamily': 'MaterialIcons',
        'matchTextDirection': true,
      },
    });
  });
}
