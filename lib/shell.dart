import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'format.dart';
import 'scope.dart';
import 'screens/catalog_screen.dart';
import 'screens/cctv_screen.dart';
import 'screens/chat_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/expenses_screen.dart';
import 'screens/receipts_screen.dart';
import 'screens/sell_screen.dart';
import 'screens/settings_screen.dart';
import 'strings.dart';
import 'theme.dart';
import 'widgets/brand.dart';
import 'widgets/kit.dart';

enum ShopTab { today, sell, stock, receipts, chat, cctv, expenses, settings }

extension ShopTabMeta on ShopTab {
  IconData get icon => switch (this) {
        ShopTab.today => Icons.grid_view_rounded,
        ShopTab.sell => Icons.point_of_sale_rounded,
        ShopTab.stock => Icons.inventory_2_outlined,
        ShopTab.receipts => Icons.receipt_long_outlined,
        ShopTab.chat => Icons.forum_outlined,
        ShopTab.cctv => Icons.videocam_outlined,
        ShopTab.expenses => Icons.payments_outlined,
        ShopTab.settings => Icons.tune_rounded,
      };

  String label(S s) => switch (this) {
        ShopTab.today => s.t('navToday'),
        ShopTab.sell => s.t('navSell'),
        ShopTab.stock => s.t('navStock'),
        ShopTab.receipts => s.t('navReceipts'),
        ShopTab.chat => s.t('navChat'),
        ShopTab.cctv => s.t('navCctv'),
        ShopTab.expenses => s.t('navExpenses'),
        ShopTab.settings => s.t('navSettings'),
      };
}

class ShopShell extends StatefulWidget {
  const ShopShell({super.key});

  @override
  State<ShopShell> createState() => _ShopShellState();
}

class _ShopShellState extends State<ShopShell> with WidgetsBindingObserver {
  ShopTab _tab = ShopTab.today;
  Timer? _idle;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _restartIdle());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _idle?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused && mounted) {
      final shop = context.shop;
      if (shop.pinEnabled) shop.lockNow();
    }
  }

  void _restartIdle() {
    _idle?.cancel();
    if (!mounted) return;
    final shop = context.shop;
    if (!shop.pinEnabled || shop.autoLockMinutes <= 0) return;
    _idle = Timer(Duration(minutes: shop.autoLockMinutes), shop.lockNow);
  }

  void _go(ShopTab tab) {
    if (_tab == tab) return;
    HapticFeedback.selectionClick();
    setState(() => _tab = tab);
    _restartIdle();
  }

  Widget _page(ShopTab tab) {
    return switch (tab) {
      ShopTab.today => DashboardScreen(onOpen: _go),
      ShopTab.sell => const SellScreen(),
      ShopTab.stock => const CatalogScreen(),
      ShopTab.receipts => const ReceiptsScreen(),
      ShopTab.chat => const ChatScreen(),
      ShopTab.cctv => const CctvScreen(),
      ShopTab.expenses => const ExpensesScreen(),
      ShopTab.settings => const SettingsScreen(),
    };
  }

  Widget _animatedPage() {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 340),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (current, previous) => Stack(
        fit: StackFit.expand,
        children: [...previous, if (current != null) current],
      ),
      transitionBuilder: (child, animation) {
        final offset = Tween(begin: const Offset(0, 0.018), end: Offset.zero).animate(animation);
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(position: offset, child: child),
        );
      },
      child: KeyedSubtree(key: ValueKey(_tab), child: _page(_tab)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shop = context.shop;
    final width = MediaQuery.sizeOf(context).width;
    final desktop = switch (shop.uiMode) {
      'desktop' => true,
      'mobile' => false,
      _ => width >= 980,
    };

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _restartIdle(),
      onPointerMove: (_) => _restartIdle(),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: ShopBackground(
          child: SafeArea(
            left: !desktop,
            right: !desktop,
            bottom: !desktop,
            child: desktop
                ? _desktop(context)
                : _mobile(context),
          ),
        ),
      ),
    );
  }

  Widget _desktop(BuildContext context) {
    final s = S(context.urdu);
    return Row(
      children: [
        _Rail(tab: _tab, onSelect: _go, s: s),
        const VerticalDivider(width: 1, color: Tok.line),
        Expanded(
          child: Column(
            children: [
              _TopBar(tab: _tab, s: s, onSelect: _go),
              const Divider(height: 1, color: Tok.line),
              Expanded(child: _animatedPage()),
            ],
          ),
        ),
      ],
    );
  }

  Widget _mobile(BuildContext context) {
    final s = S(context.urdu);
    return Column(
      children: [
        _MobileBar(s: s, tab: _tab, onSelect: _go),
        Expanded(child: _animatedPage()),
        _MobileNav(tab: _tab, onSelect: _go, s: s),
      ],
    );
  }
}

class _Rail extends StatelessWidget {
  const _Rail({required this.tab, required this.onSelect, required this.s});

  final ShopTab tab;
  final ValueChanged<ShopTab> onSelect;
  final S s;

  @override
  Widget build(BuildContext context) {
    final shop = context.shop;
    final account = shop.currentAccount;
    final low = shop.lowStock.length;

    return SizedBox(
      width: 246,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 18, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 6, bottom: 4),
              child: ShopWordmark(size: 20),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 7),
              child: Text(
                shop.storeName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Ty.body(11, color: Tok.textFaint, weight: FontWeight.w500),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              s.ur ? 'دکان' : 'Shop floor',
              style: Ty.body(10.5, color: Tok.textFaint.withValues(alpha: 0.75), weight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            _railItem(ShopTab.today, Icons.grid_view_rounded, s.t('navToday')),
            _railItem(ShopTab.sell, Icons.point_of_sale_rounded, s.t('navSell')),
            _railItem(ShopTab.stock, Icons.inventory_2_outlined, s.t('navStock'), badge: low > 0 ? '$low' : null),
            const SizedBox(height: 18),
            Text(
              s.ur ? 'رقم' : 'Money',
              style: Ty.body(10.5, color: Tok.textFaint.withValues(alpha: 0.75), weight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            _railItem(ShopTab.receipts, Icons.receipt_long_outlined, s.t('navReceipts')),
            _railItem(ShopTab.expenses, Icons.payments_outlined, s.t('navExpenses')),
            const SizedBox(height: 18),
            Text(
              s.ur ? 'دکان کی نگرانی' : 'Shop watch',
              style: Ty.body(10.5, color: Tok.textFaint.withValues(alpha: 0.75), weight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            _railItem(ShopTab.chat, Icons.forum_outlined, s.t('navChat')),
            _railItem(ShopTab.cctv, Icons.videocam_outlined, s.t('navCctv')),
            const Spacer(),
            if (shop.pinEnabled)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: SizedBox(
                  width: double.infinity,
                  child: GhostButton(
                    label: s.t('lockNow'),
                    icon: Icons.lock_outline_rounded,
                    height: 40,
                    onPressed: shop.lockNow,
                  ),
                ),
              ),
            Container(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.025),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Tok.line),
              ),
              child: Row(
                children: [
                  AvatarBadge(name: account?.name ?? 'Shop', hue: account?.hue ?? 38, size: 32),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          account?.name ?? s.t('account'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Ty.body(12.5, weight: FontWeight.w600, color: Tok.text),
                        ),
                        Text(
                          account?.provider == 'google' ? s.t('connected') : s.t('notConnected'),
                          style: Ty.body(10, color: account?.provider == 'google' ? Tok.mint : Tok.textFaint),
                        ),
                      ],
                    ),
                  ),
                  IconSquare(
                    icon: Icons.tune_rounded,
                    size: 30,
                    tooltip: s.t('navSettings'),
                    onTap: () => onSelect(ShopTab.settings),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _railItem(ShopTab target, IconData icon, String label, {String? badge}) {
    final active = tab == target;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: active ? Tok.brass.withValues(alpha: 0.10) : Colors.transparent,
        borderRadius: BorderRadius.circular(11),
        child: InkWell(
          borderRadius: BorderRadius.circular(11),
          onTap: () => onSelect(target),
          hoverColor: Colors.white.withValues(alpha: 0.035),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: active ? Tok.brass.withValues(alpha: 0.22) : Colors.transparent),
            ),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  width: 3,
                  height: 16,
                  margin: const EdgeInsetsDirectional.only(end: 9),
                  decoration: BoxDecoration(
                    color: active ? Tok.brass : Colors.transparent,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Icon(icon, size: 17.5, color: active ? Tok.brass : Tok.textDim),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Ty.body(
                      12.5,
                      color: active ? Tok.text : Tok.textDim,
                      weight: active ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ),
                if (badge != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                    decoration: BoxDecoration(
                      color: Tok.coral.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Text(badge, style: Ty.mono(10, color: Tok.coral, weight: FontWeight.w600)),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.tab, required this.s, required this.onSelect});

  final ShopTab tab;
  final S s;
  final ValueChanged<ShopTab> onSelect;

  @override
  Widget build(BuildContext context) {
    final shop = context.shop;
    return SizedBox(
      height: 74,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(26, 0, 22, 0),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tab.label(s), style: Ty.display(21, spacing: -0.6, urdu: s.ur)),
                  const SizedBox(height: 3),
                  Text(
                    '${shop.storeName} · ${dayLabel(DateTime.now())}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Ty.mono(10.5, color: Tok.textFaint),
                  ),
                ],
              ),
            ),
            _LangToggle(s: s, compact: false),
            const SizedBox(width: 10),
            if (tab != ShopTab.sell)
              PrimaryButton(
                label: s.t('newSale'),
                icon: Icons.point_of_sale_rounded,
                height: 40,
                onPressed: () => onSelect(ShopTab.sell),
              ),
            if (!shop.pinEnabled)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 10),
                child: IconSquare(
                  icon: Icons.lock_open_rounded,
                  tooltip: s.t('pinLock'),
                  onTap: () => onSelect(ShopTab.settings),
                ),
              )
            else
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 10),
                child: IconSquare(
                  icon: Icons.lock_outline_rounded,
                  tooltip: s.t('lockNow'),
                  onTap: shop.lockNow,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MobileBar extends StatelessWidget {
  const _MobileBar({required this.s, required this.tab, required this.onSelect});

  final S s;
  final ShopTab tab;
  final ValueChanged<ShopTab> onSelect;

  @override
  Widget build(BuildContext context) {
    final shop = context.shop;
    final account = shop.currentAccount;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 12, 6),
      child: Row(
        children: [
          ShopGlyph(size: 30),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  shop.storeName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Ty.display(14, spacing: -0.3, urdu: s.ur),
                ),
                Text(
                  tab.label(s),
                  style: Ty.body(10.5, color: Tok.textFaint, urdu: s.ur),
                ),
              ],
            ),
          ),
          _LangToggle(s: s, compact: true),
          const SizedBox(width: 6),
          if (shop.pinEnabled)
            IconSquare(
              icon: Icons.lock_outline_rounded,
              size: 34,
              onTap: shop.lockNow,
              tooltip: s.t('lockNow'),
            ),
          const SizedBox(width: 6),
          GestureDetector(
            onTap: () => onSelect(ShopTab.settings),
            child: AvatarBadge(name: account?.name ?? 'S', hue: account?.hue ?? 38, size: 32),
          ),
        ],
      ),
    );
  }
}

class _LangToggle extends StatelessWidget {
  const _LangToggle({required this.s, required this.compact});

  final S s;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.03),
      shape: StadiumBorder(side: BorderSide(color: Tok.line)),
      child: InkWell(
        borderRadius: BorderRadius.circular(99),
        onTap: () => context.shop.setLanguage(!s.ur),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: compact ? 9 : 12, vertical: compact ? 6 : 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.translate_rounded, size: 13, color: Tok.textDim),
              const SizedBox(width: 5),
              Text(
                s.ur ? 'اردو' : 'EN',
                style: Ty.body(11, weight: FontWeight.w600, color: Tok.textDim),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MobileNav extends StatelessWidget {
  const _MobileNav({required this.tab, required this.onSelect, required this.s});

  final ShopTab tab;
  final ValueChanged<ShopTab> onSelect;
  final S s;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF0E131A),
        border: Border(top: BorderSide(color: Tok.line)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 66,
          child: Row(
            children: [
              _tabItem(ShopTab.today, Icons.grid_view_rounded, s.t('navToday')),
              _tabItem(ShopTab.sell, Icons.point_of_sale_rounded, s.t('navSell'), raised: true),
              _tabItem(ShopTab.stock, Icons.inventory_2_outlined, s.t('navStock')),
              _tabItem(ShopTab.chat, Icons.forum_outlined, s.t('navChat')),
              _moreItem(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tabItem(ShopTab target, IconData icon, String label, {bool raised = false}) {
    final active = tab == target;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onSelect(target),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (raised)
              Transform.translate(
                offset: const Offset(0, -13),
                child: Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: Tok.brassGradient,
                    boxShadow: [
                      BoxShadow(
                        color: Tok.brass.withValues(alpha: 0.35),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Icon(icon, size: 23, color: const Color(0xFF1B1305)),
                ),
              )
            else
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: active ? Tok.brass.withValues(alpha: 0.12) : Colors.transparent,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(icon, size: 21, color: active ? Tok.brass : Tok.textFaint),
              ),
            Transform.translate(
              offset: raised ? const Offset(0, -8) : Offset.zero,
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Ty.body(
                  9.5,
                  color: raised ? Tok.brass : (active ? Tok.text : Tok.textFaint),
                  weight: active || raised ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _moreItem(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _openMore(context),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: const Icon(Icons.more_horiz_rounded, size: 21, color: Tok.textFaint),
            ),
            Text(s.t('navMore'), style: Ty.body(9.5, color: Tok.textFaint)),
          ],
        ),
      ),
    );
  }

  void _openMore(BuildContext context) {
    showShopSheet<void>(
      context,
      maxWidth: 520,
      builder: (c) => SheetFrame(
        title: s.t('moreSheet'),
        child: Column(
          children: [
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 2.5,
              children: [
                _moreTile(c, ShopTab.receipts, s.t('navReceipts'), Icons.receipt_long_outlined),
                _moreTile(c, ShopTab.expenses, s.t('navExpenses'), Icons.payments_outlined),
                _moreTile(c, ShopTab.cctv, s.t('navCctv'), Icons.videocam_outlined),
                _moreTile(c, ShopTab.settings, s.t('navSettings'), Icons.tune_rounded),
              ],
            ),
            const SizedBox(height: 10),
            if (context.shop.pinEnabled)
              SizedBox(
                width: double.infinity,
                child: GhostButton(
                  label: s.t('lockNow'),
                  icon: Icons.lock_outline_rounded,
                  expand: true,
                  onPressed: () {
                    Navigator.of(c).pop();
                    context.shop.lockNow();
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _moreTile(BuildContext context, ShopTab target, String label, IconData icon) {
    return Panel(
      color: Colors.white.withValues(alpha: 0.025),
      border: true,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      radius: 13,
      onTap: () {
        Navigator.of(context).pop();
        onSelect(target);
      },
      child: Row(
        children: [
          Icon(icon, size: 18, color: Tok.brass),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Ty.body(12.5, color: Tok.text, weight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}
