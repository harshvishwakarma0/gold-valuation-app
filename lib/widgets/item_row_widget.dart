import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../app_theme.dart';
import '../models/valuation_item.dart';
import '../providers/valuation_provider.dart';

class ItemRowWidget extends StatefulWidget {
  final ValuationItem item;
  final int index;
  final double goldRate;
  final void Function({
    String? description,
    int? totalArticles,
    double? grossWeight,
    double? stoneWeight,
    double? finenessPercent,
    double? goldRateValuation,
    double? diamondWeightCt,
    double? diamondRate,
  }) onUpdate;
  final VoidCallback onRemove;

  const ItemRowWidget({
    super.key,
    required this.item,
    required this.index,
    required this.goldRate,
    required this.onUpdate,
    required this.onRemove,
  });

  @override
  State<ItemRowWidget> createState() => _ItemRowWidgetState();
}

class _ItemRowWidgetState extends State<ItemRowWidget> {
  late TextEditingController _descCtrl;
  late TextEditingController _articlesCtrl;
  late TextEditingController _grossCtrl;
  late TextEditingController _stoneCtrl;
  late TextEditingController _finenessCtrl;
  late TextEditingController _goldRateCtrl;
  late TextEditingController _diamondWtCtrl;
  late TextEditingController _diamondRateCtrl;

  bool _pressed = false;
  bool _showDiamond = false;
  late String _selectedKarat;

  /// Reverse-lookup karat label from fineness percent.
  static String _karatFromFineness(double fineness) {
    for (final entry in kKaratFineness.entries) {
      if ((entry.value - fineness).abs() < 0.5) return entry.key;
    }
    return 'Custom';
  }

  // All karat options including "Custom" for manual fineness override
  static const _karatOptions = ['24k', '22k', '21k', '20k', '18k', '14k', 'Custom'];

  Color get _cardColor =>
      AppTheme.itemCardColors[widget.index % AppTheme.itemCardColors.length];

  @override
  void initState() {
    super.initState();
    final it = widget.item;
    _descCtrl = TextEditingController(text: it.description);
    _articlesCtrl = TextEditingController(
        text: it.totalArticles > 0 ? it.totalArticles.toString() : '1');
    _grossCtrl = TextEditingController(
        text: it.grossWeight > 0 ? it.grossWeight.toStringAsFixed(3) : '');
    _stoneCtrl = TextEditingController(
        text: it.stoneWeight > 0 ? it.stoneWeight.toStringAsFixed(3) : '');
    _finenessCtrl = TextEditingController(
        text: it.finenessPercent.toStringAsFixed(1));
    _goldRateCtrl = TextEditingController(
        text: it.goldRateValuation > 0
            ? it.goldRateValuation.toStringAsFixed(2)
            : widget.goldRate.toStringAsFixed(2));
    _diamondWtCtrl = TextEditingController(
        text: it.diamondWeightCt > 0
            ? it.diamondWeightCt.toStringAsFixed(3)
            : '');
    _diamondRateCtrl = TextEditingController(
        text: it.diamondRate > 0 ? it.diamondRate.toStringAsFixed(2) : '');

    _showDiamond = it.diamondWeightCt > 0 || it.diamondRate > 0;
    _selectedKarat = _karatFromFineness(it.finenessPercent);
  }

  @override
  void dispose() {
    _descCtrl.dispose();
    _articlesCtrl.dispose();
    _grossCtrl.dispose();
    _stoneCtrl.dispose();
    _finenessCtrl.dispose();
    _goldRateCtrl.dispose();
    _diamondWtCtrl.dispose();
    _diamondRateCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final it = widget.item;
    final cardColor = _cardColor;

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.98 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(30),
            boxShadow: const [
              BoxShadow(
                color: Color(0x1A000000),
                blurRadius: 12,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Header: index + description + remove ──────────────────
                Row(
                  children: [
                    _indexPill(),
                    const SizedBox(width: 10),
                    Expanded(child: _descField()),
                    _removeButton(),
                  ],
                ),
                const SizedBox(height: 12),

                // ── Row 1: Articles + Gross weight + Stone weight ─────────
                Row(
                  children: [
                    SizedBox(
                      width: 70,
                      child: _field(
                        controller: _articlesCtrl,
                        label: 'Articles',
                        keyboard: TextInputType.number,
                        formatters: [FilteringTextInputFormatter.digitsOnly],
                        onChanged: (v) => widget.onUpdate(
                            totalArticles: int.tryParse(v) ?? 1),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _field(
                        controller: _grossCtrl,
                        label: 'Gross (g)',
                        suffix: 'g',
                        onChanged: (v) => widget.onUpdate(
                            grossWeight: double.tryParse(v) ?? 0.0),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _field(
                        controller: _stoneCtrl,
                        label: 'Stone (g)',
                        suffix: 'g',
                        onChanged: (v) => widget.onUpdate(
                            stoneWeight: double.tryParse(v) ?? 0.0),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // ── Row 2: Karat + Fineness + Gold Rate ───────────────────
                Row(
                  children: [
                    // Karat dropdown
                    _karatDropdown(),
                    const SizedBox(width: 8),
                    // Fineness — shown only when Custom selected
                    if (_selectedKarat == 'Custom') ...[
                      Expanded(
                        child: _field(
                          controller: _finenessCtrl,
                          label: 'Fineness %',
                          suffix: '%',
                          onChanged: (v) => widget.onUpdate(
                              finenessPercent: double.tryParse(v) ?? 91.6),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Expanded(
                      child: _field(
                        controller: _goldRateCtrl,
                        label: 'Gold Rate ₹/g',
                        prefix: '₹',
                        onChanged: (v) => widget.onUpdate(
                            goldRateValuation: double.tryParse(v) ?? 0.0),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // ── Gold value row ─────────────────────────────────────────
                _valueLine(
                  Icons.electric_bolt_rounded,
                  'Net: ${it.netWeight.toStringAsFixed(3)} g  ×  '
                  '₹${it.goldRatePerKarat.toStringAsFixed(2)}/g',
                  'Gold  ₹${_fmt(it.goldValue)}',
                ),
                const SizedBox(height: 6),

                // ── Diamond toggle ─────────────────────────────────────────
                GestureDetector(
                  onTap: () => setState(() => _showDiamond = !_showDiamond),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _showDiamond
                            ? Icons.diamond_rounded
                            : Icons.add_circle_outline_rounded,
                        size: 14,
                        color: AppTheme.textOnLight.withValues(alpha: 0.8),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _showDiamond ? 'Diamond Details' : 'Add Diamond',
                        style: TextStyle(
                          color: AppTheme.textOnLight.withValues(alpha: 0.9),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),

                // ── Diamond fields (collapsible) ──────────────────────────
                if (_showDiamond) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _field(
                          controller: _diamondWtCtrl,
                          label: 'Diamond (ct)',
                          suffix: 'ct',
                          onChanged: (v) => widget.onUpdate(
                              diamondWeightCt: double.tryParse(v) ?? 0.0),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _field(
                          controller: _diamondRateCtrl,
                          label: 'Diamond Rate ₹/ct',
                          prefix: '₹',
                          onChanged: (v) => widget.onUpdate(
                              diamondRate: double.tryParse(v) ?? 0.0),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  _valueLine(
                    Icons.diamond_rounded,
                    '${it.diamondWeightCt.toStringAsFixed(3)} ct  ×  '
                    '₹${_fmt(it.diamondRate)}/ct',
                    'Diamond  ₹${_fmt(it.diamondValue)}',
                  ),
                ],
                const SizedBox(height: 10),

                // ── Appraised value total ──────────────────────────────────
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppTheme.textOnLight.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'APPRAISED VALUE',
                        style: TextStyle(
                          color: AppTheme.textOnLight.withValues(alpha: 0.8),
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                        ),
                      ),
                      Text(
                        '₹${_fmt(it.appraisedValue)}',
                        style: const TextStyle(
                          color: AppTheme.textOnLight,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Small helpers ──────────────────────────────────────────────────────────

  String _fmt(double v) => v == 0 ? '0.00' : v.toStringAsFixed(2);

  Widget _karatDropdown() {
    return Container(
      height: 42,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: AppTheme.textOnLight.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedKarat,
          dropdownColor: AppTheme.itemCardColors[
              widget.index % AppTheme.itemCardColors.length],
          style: const TextStyle(
            color: AppTheme.textOnLight,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
          icon: Icon(
            Icons.keyboard_arrow_down_rounded,
            color: AppTheme.textOnLight.withValues(alpha: 0.6),
            size: 16,
          ),
          items: _karatOptions
              .map((k) => DropdownMenuItem(
                    value: k,
                    child: Text(k),
                  ))
              .toList(),
          onChanged: (k) {
            if (k == null) return;
            setState(() => _selectedKarat = k);
            if (k != 'Custom') {
              final fineness = kKaratFineness[k] ?? 91.6;
              _finenessCtrl.text = fineness.toStringAsFixed(1);
              widget.onUpdate(finenessPercent: fineness);
            }
          },
        ),
      ),
    );
  }

  Widget _indexPill() => Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: AppTheme.textOnLight.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(50),
        ),
        child: Center(
          child: Text(
            '${widget.index + 1}',
            style: const TextStyle(
              color: AppTheme.textOnLight,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      );

  Widget _removeButton() => GestureDetector(
        onTap: widget.onRemove,
        child: Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: AppTheme.textOnLight.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(50),
          ),
          child: const Icon(Icons.close_rounded,
              size: 14, color: AppTheme.textOnLight),
        ),
      );

  Widget _descField() => TextField(
        controller: _descCtrl,
        style: const TextStyle(
          color: AppTheme.textOnLight,
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
        decoration: InputDecoration(
          hintText: 'Item description (e.g. Ring)',
          hintStyle: TextStyle(
            color: AppTheme.textOnLight.withValues(alpha: 0.5),
            fontSize: 15,
            fontWeight: FontWeight.w400,
          ),
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          contentPadding: EdgeInsets.zero,
          isDense: true,
          filled: false,
        ),
        textCapitalization: TextCapitalization.sentences,
        onChanged: (v) => widget.onUpdate(description: v),
      );

  Widget _field({
    required TextEditingController controller,
    required String label,
    String? suffix,
    String? prefix,
    TextInputType? keyboard,
    List<TextInputFormatter>? formatters,
    required void Function(String) onChanged,
  }) =>
      TextField(
        controller: controller,
        style: const TextStyle(
          color: AppTheme.textOnLight,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(
              color: AppTheme.textOnLight.withValues(alpha: 0.65), fontSize: 11),
          suffixText: suffix,
          suffixStyle: TextStyle(
              color: AppTheme.textOnLight.withValues(alpha: 0.65), fontSize: 11),
          prefixText: prefix,
          prefixStyle: TextStyle(
              color: AppTheme.textOnLight.withValues(alpha: 0.65), fontSize: 11),
          filled: true,
          fillColor: AppTheme.textOnLight.withValues(alpha: 0.15),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
                color: AppTheme.textOnLight.withValues(alpha: 0.5), width: 1.5),
          ),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          isDense: true,
        ),
        keyboardType: keyboard ??
            const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: formatters ??
            [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*'))],
        onChanged: onChanged,
      );

  Widget _valueLine(IconData icon, String left, String right) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(icon,
                  size: 12,
                  color: AppTheme.textOnLight.withValues(alpha: 0.6)),
              const SizedBox(width: 4),
              Text(
                left,
                style: TextStyle(
                  color: AppTheme.textOnLight.withValues(alpha: 0.7),
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          Text(
            right,
            style: TextStyle(
              color: AppTheme.textOnLight.withValues(alpha: 0.9),
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      );
}
