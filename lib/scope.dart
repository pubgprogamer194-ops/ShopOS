import 'package:flutter/widgets.dart';

import 'store.dart';
import 'strings.dart';

/// Makes the live shop available to every screen without a provider package.
class ShopScope extends InheritedNotifier<Workspace> {
  const ShopScope({super.key, required Workspace workspace, required super.child})
      : super(notifier: workspace);

  static Workspace of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<ShopScope>();
    assert(scope != null, 'ShopScope is missing above this widget');
    return scope!.notifier!;
  }
}

extension ShopContext on BuildContext {
  Workspace get shop => ShopScope.of(this);
  bool get urdu => ShopScope.of(this).urdu;
  S get s => S(urdu);
  String t(String key) => s.t(key);
}
