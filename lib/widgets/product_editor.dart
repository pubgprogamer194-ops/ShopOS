import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models.dart';
import '../scope.dart';
import '../screens/scanner_sheet.dart';
import '../strings.dart';
import '../theme.dart';
import 'kit.dart';

Future<void> showProductEditor(
  BuildContext context, {
  Product? product,
  String initialBarcode = '',
  String initialName = '',
}) {
  return showShopSheet<void>(
    context,
    maxWidth: 560,
    builder: (c) => _ProductEditor(
      product: product,
      initialBarcode: initialBarcode,
      initialName: initialName,
    ),
  );
}

class _ProductEditor extends StatefulWidget {
  const _ProductEditor({this.product, this.initialBarcode = '', this.initialName = ''});

  final Product? product;
  final String initialBarcode;
  final String initialName;

  @override
  State<_ProductEditor> createState() => _ProductEditorState();
}

class _ProductEditorState extends State<_ProductEditor> {
  late final TextEditingController _name;
  late final TextEditingController _barcode;
  late final TextEditingController _serial;
  late final TextEditingController _price;
  late final TextEditingController _cost;
  late final TextEditingController _stock;
  late final TextEditingController _category;
  late final TextEditingController _reorder;
  String? _error;

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    _name = TextEditingController(text: p?.name ?? widget.initialName);
    _barcode = TextEditingController(text: p?.barcode ?? widget.initialBarcode);
    _serial = TextEditingController(text: p?.serial ?? '');
    _price = TextEditingController(text: p == null ? '' : _num(p.price));
    _cost = TextEditingController(text: p == null ? '' : _num(p.cost));
    _stock = TextEditingController(text: p == null ? '0' : '${p.stock}');
    _category = TextEditingController(text: p?.category ?? 'General');
    _reorder = TextEditingController(text: p == null ? '3' : '${p.reorderAt}');
  }

  @override
  void dispose() {
    for (final c in [_name, _barcode, _serial, _price, _cost, _stock, _category, _reorder]) {
      c.dispose();
    }
    super.dispose();
  }

  String _num(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString();

  Future<void> _scan() async {
    final code = await showScanner(context);
    if (code != null) setState(() => _barcode.text = code);
  }

  void _save() {
    final s = S(context.urdu);
    final shop = context.shop;
    final name = _name.text.trim();
    final price = double.tryParse(_price.text.trim().replaceAll(',', '')) ?? 0;
    final code = _barcode.text.trim();
    if (name.isEmpty) {
      setState(() => _error = s.t('required'));
      return;
    }
    if (!shop.codeAvailable(code, exceptId: widget.product?.id)) {
      setState(() => _error = s.t('codeTaken'));
      return;
    }
    final cost = double.tryParse(_cost.text.trim().replaceAll(',', '')) ?? 0;
    final stock = int.tryParse(_stock.text.trim()) ?? 0;
    final reorder = int.tryParse(_reorder.text.trim()) ?? 3;
    final category = _category.text.trim();

    if (widget.product == null) {
      shop.addProduct(
        name: name,
        barcode: code,
        serial: _serial.text.trim(),
        price: price,
        cost: cost,
        stock: stock,
        category: category,
        reorderAt: reorder,
      );
    } else {
      shop.updateProduct(
        widget.product!.copyWith(
          name: name,
          barcode: code,
          serial: _serial.text.trim(),
          price: price,
          cost: cost,
          stock: stock,
          category: category,
          reorderAt: reorder,
        ),
      );
    }
    HapticFeedback.mediumImpact();
    Navigator.of(context).pop();
    shopToast(context, s.t('productSaved'));
  }

  @override
  Widget build(BuildContext context) {
    final s = S(context.urdu);
    final editing = widget.product != null;
    return SheetFrame(
      title: editing ? s.t('editProduct') : s.t('addProduct'),
      subtitle: s.t('searchScan'),
      maxWidth: 560,
      footer: Row(
        children: [
          if (editing)
            IconSquare(
              icon: Icons.delete_outline_rounded,
              color: Tok.coral,
              tooltip: s.t('delete'),
              onTap: () async {
                final ok = await shopConfirm(
                  context,
                  title: s.t('deleteProductQ'),
                  confirm: s.t('delete'),
                  danger: true,
                );
                if (!ok || !context.mounted) return;
                context.shop.deleteProduct(widget.product!.id);
                Navigator.of(context).pop();
                shopToast(context, s.t('productDeleted'), icon: Icons.delete_outline_rounded);
              },
            ),
          if (editing) const SizedBox(width: 10),
          Expanded(
            child: GhostButton(
              label: s.t('cancel'),
              expand: true,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: PrimaryButton(
              label: s.t('save'),
              icon: Icons.check_rounded,
              expand: true,
              onPressed: _save,
            ),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Field(
            controller: _name,
            label: s.t('productName'),
            hint: s.ur ? 'مثلاً: دال چنا ۱ کلو' : 'e.g. Daal Chana 1kg',
            icon: Icons.inventory_2_outlined,
            autofocus: true,
            action: TextInputAction.next,
            urdu: s.ur,
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Field(
                  controller: _barcode,
                  label: s.t('barcode'),
                  hint: '8901234567890',
                  icon: Icons.qr_code_2_rounded,
                  keyboard: TextInputType.number,
                  action: TextInputAction.next,
                  error: _error,
                  onChanged: (_) {
                    if (_error != null) setState(() => _error = null);
                  },
                ),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(bottom: 0),
                child: IconSquare(icon: Icons.qr_code_scanner_rounded, size: 46, tooltip: s.t('scanBarcode'), onTap: _scan),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Field(
            controller: _serial,
            label: s.t('serial'),
            hint: 'SN-0000',
            icon: Icons.tag_rounded,
            action: TextInputAction.next,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Field(
                  controller: _price,
                  label: s.t('price'),
                  hint: '0',
                  icon: Icons.sell_outlined,
                  keyboard: const TextInputType.numberWithOptions(decimal: true),
                  action: TextInputAction.next,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Field(
                  controller: _cost,
                  label: s.t('cost'),
                  hint: '0',
                  icon: Icons.local_shipping_outlined,
                  keyboard: const TextInputType.numberWithOptions(decimal: true),
                  action: TextInputAction.next,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Field(
                  controller: _stock,
                  label: s.t('stock'),
                  hint: '0',
                  icon: Icons.widgets_outlined,
                  keyboard: TextInputType.number,
                  action: TextInputAction.next,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Field(
                  controller: _reorder,
                  label: s.t('reorderLevel'),
                  hint: '3',
                  icon: Icons.notification_important_outlined,
                  keyboard: TextInputType.number,
                  action: TextInputAction.next,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Field(
            controller: _category,
            label: s.t('category'),
            hint: 'Grocery',
            icon: Icons.category_outlined,
            action: TextInputAction.done,
            onSubmitted: (_) => _save(),
            urdu: s.ur,
          ),
        ],
      ),
    );
  }
}
