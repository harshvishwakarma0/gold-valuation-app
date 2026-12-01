import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../app_theme.dart';

class SummaryCard extends StatelessWidget {
  final double grossTotal;
  final double netTotal;
  final double goldRate;
  final double taxPercent;
  final double taxAmount;
  final double grandTotal;
  final double totalGoldValue;
  final double totalDiamondValue;
  final double totalAppraisedValue;

  const SummaryCard({
    super.key,
    required this.grossTotal,
    required this.netTotal,
    required this.goldRate,
    required this.taxPercent,
    required this.taxAmount,
    required this.grandTotal,
    this.totalGoldValue = 0,
    this.totalDiamondValue = 0,
    this.totalAppraisedValue = 0,
  });

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat('#,##0.00', 'en_IN');
    final cs = Theme.of(context).colorScheme;
    final hasDiamond = totalDiamondValue > 0;

    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(30),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Section label ────────────────────────────────────────────────
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 20, 20, 0),
            child: Text(
              'SUMMARY',
              style: TextStyle(
                color: AppTheme.accent,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.4,
              ),
            ),
          ),

          // ── Grand Total ──────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                '₹${fmt.format(grandTotal)}',
                style: const TextStyle(
                  color: AppTheme.accent,
                  fontSize: 44,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -2.0,
                  height: 1.0,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 2, 20, 0),
            child: Text(
              'Grand Total (incl. GST)',
              style: TextStyle(
                color: cs.onSurface.withValues(alpha: 0.5),
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Divider(color: cs.outline, height: 1),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              children: [
                _row(context, 'Gross Weight',
                    '${grossTotal.toStringAsFixed(3)} g'),
                const SizedBox(height: 10),
                _row(context, 'Net Weight',
                    '${netTotal.toStringAsFixed(3)} g',
                    valueBright: true),
                const SizedBox(height: 10),
                _row(context, 'Gold Value',
                    '₹${fmt.format(totalGoldValue)}'),
                if (hasDiamond) ...[
                  const SizedBox(height: 10),
                  _row(context, 'Diamond Value',
                      '₹${fmt.format(totalDiamondValue)}',
                      highlight: true),
                ],
                const SizedBox(height: 10),
                _row(context, 'Appraised Value',
                    '₹${fmt.format(totalAppraisedValue)}',
                    valueBright: true),
                const SizedBox(height: 10),
                _row(context, 'GST ($taxPercent%)',
                    '₹${fmt.format(taxAmount)}',
                    dim: true),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(
    BuildContext context,
    String label,
    String value, {
    bool valueBright = false,
    bool dim = false,
    bool highlight = false,
  }) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            color: highlight
                ? AppTheme.accent.withValues(alpha: 0.8)
                : cs.onSurface.withValues(alpha: 0.5),
            fontSize: 13,
            height: 1.4,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: dim
                ? cs.onSurface.withValues(alpha: 0.5)
                : highlight
                    ? AppTheme.accent
                    : cs.onSurface,
            fontSize: 13,
            fontWeight:
                valueBright || highlight ? FontWeight.w700 : FontWeight.w500,
            height: 1.4,
          ),
        ),
      ],
    );
  }
}
