import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../format.dart';
import '../models.dart';
import '../scope.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/kit.dart';

class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  String _filter = '';

  Future<void> _openForm() async {
    await showShopSheet<void>(
      context,
      maxWidth: 480,
      builder: (c) => SheetFrame(
        title: S(c.urdu).t('addExpense'),
        child: _ExpenseForm(
          onSaved: () {
            Navigator.of(c).pop();
            if (mounted) setState(() {});
          },
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final shop = context.shop;
    final s = S(shop.urdu);
    final wide = MediaQuery.sizeOf(context).width >= 980;
    final pad = wide ? 26.0 : 16.0;

    final items = shop.expenses
        .where((e) => _filter.isEmpty || e.category == _filter)
        .toList();

    final grouped = <String, List<Expense>>{};
    for (final expense in items) {
      grouped.putIfAbsent(dayHeading(expense.createdAt, s.ur), () => []).add(expense);
    }
    final rows = <Widget>[];
    grouped.forEach((heading, expenses) {
      rows.add(Padding(
        padding: const EdgeInsets.fromLTRB(2, 14, 2, 8),
        child: Text(heading, style: Ty.body(11, color: Tok.textFaint, weight: FontWeight.w600)),
      ));
      for (final expense in expenses) {
        rows.add(Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _ExpenseRow(expense: expense, s: s, currency: shop.currency),
        ));
      }
    });

    final list = items.isEmpty
        ? EmptyState(
            icon: Icons.payments_outlined,
            title: s.t('noExpenses'),
            body: s.t('monthlySpend'),
            action: GhostButton(
              label: s.t('addExpense'),
              icon: Icons.add_rounded,
              onPressed: _openForm,
            ),
          )
        : ListView(padding: const EdgeInsets.only(bottom: 24), children: rows);

    final stats = Row(
      children: [
        Expanded(
          child: _stat(
            s.t('monthlySpend'),
            money(shop.expensesThisMonth, shop.currency),
            Icons.calendar_month_outlined,
            Tok.coral,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _stat(
            s.t('netToday'),
            money(shop.salesThisMonth - shop.expensesThisMonth, shop.currency),
            Icons.account_balance_wallet_outlined,
            Tok.mint,
          ),
        ),
      ],
    );

    final filters = Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final key in const ['', 'rent', 'utilities', 'salaries', 'supplies', 'transport', 'misc'])
          Pill(
            label: key.isEmpty ? s.t('allCategories') : s.t(key),
            selected: _filter == key,
            onTap: () => setState(() => _filter = key),
          ),
      ],
    );

    return Padding(
      padding: EdgeInsets.fromLTRB(pad, 14, pad, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          stats,
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: filters),
              if (wide)
                PrimaryButton(
                  label: s.t('addExpense'),
                  icon: Icons.add_rounded,
                  height: 40,
                  onPressed: _openForm,
                ),
              if (!wide)
                IconSquare(icon: Icons.add_rounded, size: 40, active: true, onTap: _openForm),
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            child: wide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: list),
                      const SizedBox(width: 14),
                      SizedBox(
                        width: 340,
                        child: Panel(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SectionTitle(title: s.t('addExpense'), hint: s.t('expenseTitle')),
                              const SizedBox(height: 14),
                              _ExpenseForm(onSaved: () => setState(() {})),
                            ],
                          ),
                        ),
                      ),
                    ],
                  )
                : list,
          ),
        ],
      ),
    );
  }

  Widget _stat(String label, String value, IconData icon, Color accent) {
    return Panel(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 15, color: accent),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: Ty.body(10.5, color: Tok.textFaint)),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(value, style: Ty.mono(13.5, color: Tok.text, weight: FontWeight.w600)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ExpenseRow extends StatelessWidget {
  const _ExpenseRow({required this.expense, required this.s, required this.currency});

  final Expense expense;
  final S s;
  final String currency;

  @override
  Widget build(BuildContext context) {
    return Panel(
      padding: const EdgeInsets.fromLTRB(13, 11, 8, 11),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: Tok.coral.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: Tok.line),
            ),
            child: const Icon(Icons.payments_outlined, size: 15, color: Tok.coral),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  expense.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Ty.body(12.5, color: Tok.text, weight: FontWeight.w500, urdu: s.ur),
                ),
                const SizedBox(height: 2),
                Text(
                  '${s.t(expense.category)} · ${clockLabel(expense.createdAt)}${expense.note.isEmpty ? '' : ' · ${expense.note}'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Ty.body(10.5, color: Tok.textFaint, urdu: s.ur),
                ),
              ],
            ),
          ),
          Text(
            '−${money(expense.amount, currency)}',
            style: Ty.mono(12, color: Tok.coral, weight: FontWeight.w500),
          ),
          const SizedBox(width: 4),
          IconSquare(
            icon: Icons.delete_outline_rounded,
            size: 28,
            tooltip: s.t('delete'),
            onTap: () => context.shop.deleteExpense(expense.id),
          ),
        ],
      ),
    );
  }
}

class _ExpenseForm extends StatefulWidget {
  const _ExpenseForm({required this.onSaved});

  final VoidCallback onSaved;

  @override
  State<_ExpenseForm> createState() => _ExpenseFormState();
}

class _ExpenseFormState extends State<_ExpenseForm> {
  final _title = TextEditingController();
  final _amount = TextEditingController();
  final _note = TextEditingController();
  String _category = 'supplies';
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  void _save() {
    final shop = context.shop;
    final s = S(shop.urdu);
    final title = _title.text.trim();
    final amount = double.tryParse(_amount.text.trim().replaceAll(',', '')) ?? 0;
    if (title.isEmpty || amount <= 0) {
      setState(() => _error = s.t('required'));
      return;
    }
    shop.addExpense(title: title, amount: amount, category: _category, note: _note.text.trim());
    _title.clear();
    _amount.clear();
    _note.clear();
    HapticFeedback.selectionClick();
    shopToast(context, s.t('expenseSaved'));
    widget.onSaved();
  }

  @override
  Widget build(BuildContext context) {
    final s = S(context.urdu);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Field(
          controller: _title,
          label: s.t('expenseTitle'),
          icon: Icons.receipt_outlined,
          action: TextInputAction.next,
          error: _error,
          urdu: s.ur,
        ),
        const SizedBox(height: 12),
        Field(
          controller: _amount,
          label: s.t('amount'),
          icon: Icons.payments_outlined,
          keyboard: const TextInputType.numberWithOptions(decimal: true),
          action: TextInputAction.next,
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final key in const ['rent', 'utilities', 'salaries', 'supplies', 'transport', 'misc'])
              Pill(
                label: s.t(key),
                selected: _category == key,
                onTap: () => setState(() => _category = key),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Field(
          controller: _note,
          label: s.t('note'),
          icon: Icons.notes_rounded,
          maxLines: 2,
          urdu: s.ur,
        ),
        const SizedBox(height: 14),
        PrimaryButton(
          label: s.t('save'),
          icon: Icons.check_rounded,
          expand: true,
          onPressed: _save,
        ),
      ],
    );
  }
}
