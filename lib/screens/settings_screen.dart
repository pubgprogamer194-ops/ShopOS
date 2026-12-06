import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../format.dart';
import '../scope.dart';
import '../services/cloud.dart';
import '../services/media_store.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/kit.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _storeName;
  late final TextEditingController _currency;
  late final TextEditingController _tax;

  @override
  void initState() {
    super.initState();
    final shop = context.shop;
    _storeName = TextEditingController(text: shop.storeName);
    _currency = TextEditingController(text: shop.currency);
    _tax = TextEditingController(text: shop.taxRate == 0 ? '0' : shop.taxRate.toString());
  }

  @override
  void dispose() {
    _storeName.dispose();
    _currency.dispose();
    _tax.dispose();
    super.dispose();
  }

  Future<void> _setPin() async {
    final s = S(context.urdu);
    final pin = await showShopSheet<String>(
      context,
      maxWidth: 400,
      builder: (c) => _PinSheet(s: s),
    );
    if (pin == null || !mounted) return;
    context.shop.setPin(pin);
    shopToast(context, s.t('pinSet'), icon: Icons.lock_outline_rounded);
  }

  void _togglePin(bool value) async {
    final shop = context.shop;
    final s = S(context.urdu);
    if (value) {
      await _setPin();
    } else {
      shop.removePin();
      shopToast(context, s.t('pinRemoved'), icon: Icons.lock_open_rounded);
    }
  }

  Future<void> _google() async {
    final s = S(context.urdu);
    if (!Cloud.configured) {
      shopToast(context, s.t('googleUnavailable'), error: true, icon: Icons.cloud_off_rounded);
      return;
    }
    try {
      await context.shop.signInWithGoogle();
    } catch (_) {
      if (mounted) shopToast(context, s.t('googleUnavailable'), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final shop = context.shop;
    final s = S(shop.urdu);
    final account = shop.currentAccount;
    final pad = MediaQuery.sizeOf(context).width >= 900 ? 26.0 : 16.0;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(pad, 14, pad, 28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Reveal(
                child: Panel(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                  child: Row(
                    children: [
                      AvatarBadge(name: account?.name ?? 'Shop', hue: account?.hue ?? 38, size: 46),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              account?.name ?? s.t('account'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Ty.display(16, spacing: -0.3, urdu: s.ur),
                            ),
                            Text(
                              account?.email.isNotEmpty == true ? account!.email : s.t('walkIn'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Ty.body(11.5, color: Tok.textFaint),
                            ),
                          ],
                        ),
                      ),
                      Tag(
                        text: Cloud.ready ? s.t('connected') : s.t('notConnected'),
                        color: Cloud.ready ? Tok.mint : Tok.textFaint,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              _section(
                title: s.t('storeProfile'),
                icon: Icons.storefront_outlined,
                children: [
                  Field(controller: _storeName, label: s.t('storeName'), icon: Icons.storefront_outlined, urdu: s.ur),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Field(
                          controller: _currency,
                          label: s.t('currency'),
                          icon: Icons.currency_rupee_rounded,
                          urdu: s.ur,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Field(
                          controller: _tax,
                          label: '${s.t('tax')} %',
                          icon: Icons.percent_rounded,
                          keyboard: const TextInputType.numberWithOptions(decimal: true),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  PrimaryButton(
                    label: s.t('saveSettings'),
                    icon: Icons.check_rounded,
                    onPressed: () {
                      context.shop.updateShop(
                        name: _storeName.text,
                        symbol: _currency.text,
                        tax: double.tryParse(_tax.text.replaceAll(',', '')) ?? 0,
                      );
                      shopToast(context, s.t('saved'));
                    },
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _section(
                title: s.t('appearance'),
                icon: Icons.translate_rounded,
                children: [
                  Text(s.t('languageSub'), style: Ty.body(11.5, color: Tok.textFaint, urdu: s.ur)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _choice(
                          label: 'English',
                          selected: !s.ur,
                          onTap: () => shop.setLanguage(false),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _choice(
                          label: 'اردو',
                          selected: s.ur,
                          onTap: () => shop.setLanguage(true),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(s.t('interface'), style: Ty.body(11.5, color: Tok.textFaint, urdu: s.ur)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      for (final mode in const ['auto', 'desktop', 'mobile'])
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsetsDirectional.only(end: 8),
                            child: _choice(
                              label: mode == 'auto'
                                  ? s.t('automatic')
                                  : mode == 'desktop'
                                      ? s.t('desktopUi')
                                      : s.t('mobileUi'),
                              selected: shop.uiMode == mode,
                              onTap: () => shop.updateShop(mode: mode),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _section(
                title: s.t('security'),
                icon: Icons.lock_outline_rounded,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(s.t('pinLock'), style: Ty.body(13, color: Tok.text, weight: FontWeight.w500, urdu: s.ur)),
                            const SizedBox(height: 3),
                            Text(
                              s.t('pinLockSub'),
                              style: Ty.body(11, color: Tok.textFaint, height: 1.45, urdu: s.ur),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Switch(
                        value: shop.pinEnabled,
                        onChanged: _togglePin,
                        activeThumbColor: const Color(0xFF1B1305),
                        activeTrackColor: Tok.brass,
                        inactiveTrackColor: Tok.surfaceHighest,
                        inactiveThumbColor: Tok.textFaint,
                      ),
                    ],
                  ),
                  if (shop.pinEnabled) ...[
                    const Divider(height: 22, color: Tok.line),
                    Text(s.t('autoLock'), style: Ty.body(11.5, color: Tok.textFaint, urdu: s.ur)),
                    const SizedBox(height: 9),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final minutes in const [0, 1, 5, 15, 30])
                          Pill(
                            label: minutes == 0 ? s.t('never') : '$minutes ${s.t('minutes')}',
                            selected: shop.autoLockMinutes == minutes,
                            onTap: () => shop.updateShop(autoLock: minutes),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: GhostButton(
                            label: s.t('changePin'),
                            icon: Icons.pin_outlined,
                            expand: true,
                            onPressed: _setPin,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: PrimaryButton(
                            label: s.t('lockNow'),
                            icon: Icons.lock_outline_rounded,
                            expand: true,
                            onPressed: shop.lockNow,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 14),
              _section(
                title: s.t('cloudBackend'),
                icon: Icons.cloud_outlined,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          s.t('cloudBackendSub'),
                          style: Ty.body(11.5, color: Tok.textFaint, height: 1.5, urdu: s.ur),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Tag(
                        text: Cloud.ready ? s.t('connected') : s.t('notConnected'),
                        color: Cloud.ready ? Tok.mint : Tok.textFaint,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  GhostButton(
                    label: account?.provider == 'google' ? s.t('connected') : s.t('continueGoogle'),
                    icon: Icons.account_circle_outlined,
                    expand: true,
                    onPressed: _google,
                  ),
                  if (!Cloud.configured) ...[
                    const SizedBox(height: 10),
                    Text(
                      'Build with --dart-define=SUPABASE_URL=… and --dart-define=SUPABASE_ANON_KEY=… to turn on Google sign-in, the shared chat room and sync.',
                      style: Ty.body(10.5, color: Tok.textFaint, height: 1.5),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 14),
              _section(
                title: s.t('data'),
                icon: Icons.storage_outlined,
                children: [
                  FutureBuilder<int>(
                    future: MediaStore.usedBytes(),
                    builder: (context, snapshot) {
                      final used = snapshot.data ?? 0;
                      return Row(
                        children: [
                          Text(s.t('storage'), style: Ty.body(12, color: Tok.textDim)),
                          const Spacer(),
                          Text(bytesLabel(used), style: Ty.mono(12, color: Tok.text)),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 14),
                  GhostButton(
                    label: s.t('resetData'),
                    icon: Icons.delete_forever_outlined,
                    color: Tok.coral,
                    expand: true,
                    onPressed: () async {
                      final ok = await shopConfirm(
                        context,
                        title: s.t('resetData'),
                        body: s.t('resetQ'),
                        confirm: s.t('reset'),
                        danger: true,
                      );
                      if (!ok || !mounted) return;
                      HapticFeedback.heavyImpact();
                      await context.shop.resetEverything();
                    },
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _section(
                title: s.t('about'),
                icon: Icons.info_outline_rounded,
                children: [
                  Row(
                    children: [
                      Text(s.t('version'), style: Ty.body(12, color: Tok.textDim)),
                      const Spacer(),
                      Text('ShopOS 1.0.0 · build 1', style: Ty.mono(11, color: Tok.textDim)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Flutter · Android APK · iOS IPA · Windows EXE',
                    style: Ty.body(10.5, color: Tok.textFaint),
                  ),
                ],
              ),
              if (shop.hasAccount) ...[
                const SizedBox(height: 14),
                GhostButton(
                  label: s.t('signOut'),
                  icon: Icons.logout_rounded,
                  color: Tok.coral,
                  expand: true,
                  onPressed: () async {
                    final ok = await shopConfirm(
                      context,
                      title: s.t('signOut'),
                      body: s.t('signOutQ'),
                      confirm: s.t('signOut'),
                      danger: true,
                    );
                    if (ok) await context.shop.signOut();
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _section({required String title, required IconData icon, required List<Widget> children}) {
    return Reveal(
      delay: 60,
      child: Panel(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 15, color: Tok.brass),
                const SizedBox(width: 8),
                Text(title, style: Ty.display(14.5, spacing: -0.3, urdu: context.shop.urdu)),
              ],
            ),
            const SizedBox(height: 14),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _choice({required String label, required bool selected, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 10),
        decoration: BoxDecoration(
          color: selected ? Tok.brass.withValues(alpha: 0.14) : Colors.white.withValues(alpha: 0.025),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: selected ? Tok.brass.withValues(alpha: 0.45) : Tok.line),
        ),
        child: Center(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Ty.body(
              12,
              weight: selected ? FontWeight.w600 : FontWeight.w400,
              color: selected ? Tok.brassBright : Tok.textDim,
            ),
          ),
        ),
      ),
    );
  }
}

class _PinSheet extends StatefulWidget {
  const _PinSheet({required this.s});
  final S s;

  @override
  State<_PinSheet> createState() => _PinSheetState();
}

class _PinSheetState extends State<_PinSheet> {
  final _first = TextEditingController();
  final _second = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _first.dispose();
    _second.dispose();
    super.dispose();
  }

  void _save() {
    final a = _first.text.trim();
    final b = _second.text.trim();
    if (a.length < 4) {
      setState(() => _error = widget.s.t('required'));
      return;
    }
    if (a != b) {
      setState(() => _error = widget.s.t('pinMismatch'));
      return;
    }
    Navigator.of(context).pop(a);
  }

  @override
  Widget build(BuildContext context) {
    return SheetFrame(
      title: widget.s.t('setPin'),
      maxWidth: 400,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Field(
            controller: _first,
            label: widget.s.t('enterPin'),
            icon: Icons.pin_outlined,
            obscure: true,
            keyboard: TextInputType.number,
            autofocus: true,
            action: TextInputAction.next,
            error: _error,
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
          ),
          const SizedBox(height: 12),
          Field(
            controller: _second,
            label: widget.s.t('confirm'),
            icon: Icons.lock_outline_rounded,
            obscure: true,
            keyboard: TextInputType.number,
            action: TextInputAction.done,
            onSubmitted: (_) => _save(),
          ),
          const SizedBox(height: 18),
          PrimaryButton(label: widget.s.t('save'), icon: Icons.check_rounded, expand: true, onPressed: _save),
        ],
      ),
    );
  }
}
