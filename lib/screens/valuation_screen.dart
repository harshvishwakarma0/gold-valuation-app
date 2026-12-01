import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../app_theme.dart';
import '../models/valuation.dart';
import '../providers/valuation_provider.dart';
import '../providers/settings_provider.dart';
import '../services/pdf_service.dart';
import '../widgets/item_row_widget.dart';
import '../widgets/summary_card.dart';
import 'history_screen.dart';
import 'settings_screen.dart';

class ValuationScreen extends StatefulWidget {
  final Valuation? editValuation;
  const ValuationScreen({super.key, this.editValuation});

  @override
  State<ValuationScreen> createState() => _ValuationScreenState();
}

class _ValuationScreenState extends State<ValuationScreen> {
  final _customerNameCtrl = TextEditingController();
  final _customerPhoneCtrl = TextEditingController();
  final _goldRateCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final _taxCtrl = TextEditingController();

  bool _initialized = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _init());
  }

  void _init() {
    final vp = context.read<ValuationProvider>();
    final sp = context.read<SettingsProvider>();

    if (widget.editValuation != null) {
        // Edit mode: load into this screen's own scoped VP (never the shared one)
        vp.loadValuationForEdit(widget.editValuation!);
        _customerNameCtrl.text = widget.editValuation!.customerName;
        _customerPhoneCtrl.text = widget.editValuation!.customerPhone;
        _goldRateCtrl.text = widget.editValuation!.goldRate.toStringAsFixed(2);
        _taxCtrl.text = widget.editValuation!.taxPercent.toStringAsFixed(1);
        _notesCtrl.text = widget.editValuation!.notes;
        // Do NOT add _syncFromProvider in edit mode — no external changes expected
      } else {
        final rate = sp.activeRate;
        final tax = sp.shopSettings?.taxPercent ?? 3.0;
        vp.setGoldRate(rate);
        vp.setTaxPercent(tax);
        vp.setGoldKarat(sp.shopSettings?.defaultKarat ?? '22k');
        _goldRateCtrl.text = rate.toStringAsFixed(2);
        _taxCtrl.text = tax.toStringAsFixed(1);
        if (vp.items.isEmpty) vp.addItem();
        // Only sync controllers from shared VP in new-valuation mode
        vp.addListener(_syncFromProvider);
      }

    setState(() => _initialized = true);
  }

  void _syncFromProvider() {
    if (!mounted) return;
    final vp = context.read<ValuationProvider>();
    // Only sync if the controller value doesn't parse to the same number
    // to avoid overwriting a value the user is actively editing.
    final parsedRate = double.tryParse(_goldRateCtrl.text);
    if (parsedRate == null || (parsedRate - vp.goldRate).abs() > 0.001) {
      _goldRateCtrl.text = vp.goldRate.toStringAsFixed(2);
    }
    final parsedTax = double.tryParse(_taxCtrl.text);
    if (parsedTax == null || (parsedTax - vp.taxPercent).abs() > 0.001) {
      _taxCtrl.text = vp.taxPercent.toStringAsFixed(1);
    }
  }

  @override
  void dispose() {
    if (_initialized && widget.editValuation == null) {
      context.read<ValuationProvider>().removeListener(_syncFromProvider);
    }
    _customerNameCtrl.dispose();
    _customerPhoneCtrl.dispose();
    _goldRateCtrl.dispose();
    _taxCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final vp = context.read<ValuationProvider>();
    vp.setCustomerName(_customerNameCtrl.text);
    vp.setCustomerPhone(_customerPhoneCtrl.text);
    vp.setNotes(_notesCtrl.text);

    final saved = await vp.saveValuation(existingId: widget.editValuation?.id);
    setState(() => _saving = false);

    if (!mounted) return;
    if (saved != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Valuation saved successfully!'),
          backgroundColor: AppTheme.cardGreen,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      );
      if (widget.editValuation != null) {
        Navigator.pop(context);
      } else {
        _showResultDialog(saved);
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(vp.error ?? 'Failed to save. Please try again.'),
          backgroundColor: AppTheme.cardRed,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 6),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          action: SnackBarAction(
            label: 'Retry',
            textColor: Colors.white,
            onPressed: _save,
          ),
        ),
      );
    }
  }

  void _resetToNew() {
    final sp = context.read<SettingsProvider>();
    final vp = context.read<ValuationProvider>();
    final rate = sp.activeRate;
    final tax = sp.shopSettings?.taxPercent ?? 3.0;
    final karat = sp.shopSettings?.defaultKarat ?? '22k';
    vp.setGoldRate(rate);
    vp.setTaxPercent(tax);
    vp.setGoldKarat(karat);
    vp.resetSession();
    _customerNameCtrl.clear();
    _customerPhoneCtrl.clear();
    _notesCtrl.clear();
    _goldRateCtrl.text = rate.toStringAsFixed(2);
    _taxCtrl.text = tax.toStringAsFixed(1);
    vp.addItem();
  }

  void _showResultDialog(Valuation v) {
    final sp = context.read<SettingsProvider>();
    final cs = Theme.of(context).colorScheme;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: cs.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      builder: (_) => _ResultSheet(
        valuation: v,
        settings: sp,
        onNewValuation: () => _resetToNew(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final bg = Theme.of(context).scaffoldBackgroundColor;

    if (!_initialized) {
      return Scaffold(
        backgroundColor: bg,
        body: Center(
          child: CircularProgressIndicator(color: cs.primary),
        ),
      );
    }

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        elevation: 0,
        title: Text(
          widget.editValuation != null ? 'Edit Valuation' : 'New Valuation',
          style: TextStyle(
            color: cs.onSurface,
            fontSize: 28,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.5,
            height: 1.2,
          ),
        ),
        leading: widget.editValuation != null
            ? BackButton(color: cs.onSurface)
            : null,
        actions: [
          _NavIconButton(
            icon: Icons.history_rounded,
            onTap: () => Navigator.push(
                context, _slideRoute(const HistoryScreen())),
          ),
          _NavIconButton(
            icon: Icons.settings_rounded,
            onTap: () => Navigator.push(
                context, _slideRoute(const SettingsScreen())),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    final cs = Theme.of(context).colorScheme;
    final bg = Theme.of(context).scaffoldBackgroundColor;

    return Consumer<ValuationProvider>(
      builder: (context, vp, _) {
        return Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                children: [
                  _sectionLabel('Customer Info'),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _inputField(
                          context: context,
                          controller: _customerNameCtrl,
                          label: 'Customer Name',
                          capitalization: TextCapitalization.words,
                          onChanged: vp.setCustomerName,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _inputField(
                          context: context,
                          controller: _customerPhoneCtrl,
                          label: 'Phone',
                          keyboardType: TextInputType.phone,
                          onChanged: vp.setCustomerPhone,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  _sectionLabel('Rate Settings'),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _inputField(
                          context: context,
                          controller: _goldRateCtrl,
                          label: 'Gold Rate (₹/g)',
                          prefixText: '₹ ',
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                                RegExp(r'^\d*\.?\d*'))
                          ],
                          onChanged: (v) {
                            final rate = double.tryParse(v);
                            if (rate != null) vp.setGoldRate(rate);
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: _karatDropdown(vp)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _inputField(
                          context: context,
                          controller: _taxCtrl,
                          label: 'GST %',
                          suffixText: '%',
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                                RegExp(r'^\d*\.?\d*'))
                          ],
                          onChanged: (v) {
                            final tax = double.tryParse(v);
                            if (tax != null) vp.setTaxPercent(tax);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      _sectionLabel('Items'),
                      const Spacer(),
                      GestureDetector(
                        onTap: vp.addItem,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: AppTheme.accent,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: const [
                              Icon(Icons.add_rounded,
                                  color: AppTheme.textOnLight, size: 16),
                              SizedBox(width: 4),
                              Text(
                                'Add Item',
                                style: TextStyle(
                                  color: AppTheme.textOnLight,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  height: 1.0,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                    ...vp.items.asMap().entries.map((e) => ItemRowWidget(
                          key: ValueKey(e.value.id),
                          item: e.value,
                          index: e.key,
                          goldRate: vp.goldRate,
                          onUpdate: ({
                            description,
                            totalArticles,
                            grossWeight,
                            stoneWeight,
                            finenessPercent,
                            goldRateValuation,
                            diamondWeightCt,
                            diamondRate,
                          }) =>
                              vp.updateItem(
                            id: e.value.id,
                            description: description,
                            totalArticles: totalArticles,
                            grossWeight: grossWeight,
                            stoneWeight: stoneWeight,
                            finenessPercent: finenessPercent,
                            goldRateValuation: goldRateValuation,
                            diamondWeightCt: diamondWeightCt,
                            diamondRate: diamondRate,
                          ),
                          onRemove: () => vp.removeItem(e.value.id),
                        )),
                  const SizedBox(height: 16),
                  _inputField(
                    context: context,
                    controller: _notesCtrl,
                    label: 'Notes (optional)',
                    maxLines: 3,
                    onChanged: vp.setNotes,
                  ),
                  const SizedBox(height: 20),
                    SummaryCard(
                      grossTotal: vp.grossTotal,
                      netTotal: vp.netTotal,
                      goldRate: vp.goldRate,
                      taxPercent: vp.taxPercent,
                      taxAmount: vp.taxAmount,
                      grandTotal: vp.grandTotal,
                      totalGoldValue: vp.totalGoldValue,
                      totalDiamondValue: vp.totalDiamondValue,
                      totalAppraisedValue: vp.totalAppraisedValue,
                    ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
            _bottomBar(vp, cs, bg),
          ],
        );
      },
    );
  }

  Widget _karatDropdown(ValuationProvider vp) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.outline),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'DEFAULT KARAT',
            style: TextStyle(
              color: cs.onSurface.withValues(alpha: 0.45),
              fontSize: 9,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.5,
            ),
          ),
          DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: vp.goldKarat,
              isDense: true,
              dropdownColor: cs.surface,
              style: TextStyle(color: cs.onSurface, fontSize: 14),
              icon: Icon(Icons.keyboard_arrow_down_rounded,
                  color: cs.onSurface.withValues(alpha: 0.5), size: 16),
              items: kKarats
                  .map((k) => DropdownMenuItem(
                        value: k,
                        child: Text(k),
                      ))
                  .toList(),
              onChanged: (v) => vp.setGoldKarat(v!),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bottomBar(ValuationProvider vp, ColorScheme cs, Color bg) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
      decoration: BoxDecoration(
        color: cs.surface,
        border: Border(top: BorderSide(color: cs.outline)),
      ),
      child: Row(
        children: [
            Expanded(
              child: _PressableButton(
                  onTap: _resetToNew,
              color: cs.outline,
              child: Text(
                'Reset',
                style: TextStyle(
                  color: cs.onSurface.withValues(alpha: 0.6),
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  height: 1.0,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: _PressableButton(
              onTap: _saving ? null : _save,
              color: AppTheme.accent,
              child: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: AppTheme.textOnLight),
                    )
                  : const Text(
                      'Save & Generate',
                      style: TextStyle(
                        color: AppTheme.textOnLight,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        height: 1.0,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionLabel(String text) => Text(
        text.toUpperCase(),
        style: const TextStyle(
          color: AppTheme.accent,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
        ),
      );

  Widget _inputField({
    required BuildContext context,
    required TextEditingController controller,
    required String label,
    TextCapitalization capitalization = TextCapitalization.none,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    String? prefixText,
    String? suffixText,
    int maxLines = 1,
    void Function(String)? onChanged,
  }) {
    final cs = Theme.of(context).colorScheme;
    return TextField(
      controller: controller,
      style: TextStyle(color: cs.onSurface, fontSize: 16),
      decoration: InputDecoration(
        labelText: label,
        labelStyle:
            TextStyle(color: cs.onSurface.withValues(alpha: 0.5), fontSize: 14),
        prefixText: prefixText,
        prefixStyle:
            TextStyle(color: cs.onSurface.withValues(alpha: 0.5)),
        suffixText: suffixText,
        suffixStyle:
            TextStyle(color: cs.onSurface.withValues(alpha: 0.5)),
        filled: true,
        fillColor: cs.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: cs.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppTheme.accent, width: 1.5),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
      textCapitalization: capitalization,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      maxLines: maxLines,
      onChanged: onChanged,
    );
  }
}

// ── Pressable button with 0.98 scale ─────────────────────────────────────────

class _PressableButton extends StatefulWidget {
  final VoidCallback? onTap;
  final Color color;
  final Widget child;

  const _PressableButton({
    required this.onTap,
    required this.color,
    required this.child,
  });

  @override
  State<_PressableButton> createState() => _PressableButtonState();
}

class _PressableButtonState extends State<_PressableButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.98 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: Container(
          height: 52,
          decoration: BoxDecoration(
            color: widget.color,
            borderRadius: BorderRadius.circular(30),
          ),
          child: Center(child: widget.child),
        ),
      ),
    );
  }
}

// ── Nav icon button with press effect ─────────────────────────────────────────

class _NavIconButton extends StatefulWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _NavIconButton({required this.icon, required this.onTap});

  @override
  State<_NavIconButton> createState() => _NavIconButtonState();
}

class _NavIconButtonState extends State<_NavIconButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.92 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: Container(
          width: 40,
          height: 40,
          margin: const EdgeInsets.only(right: 4),
          decoration: BoxDecoration(
            color: cs.surface,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(widget.icon,
              color: cs.onSurface.withValues(alpha: 0.5), size: 20),
        ),
      ),
    );
  }
}

// ── Slide route helper ────────────────────────────────────────────────────────

PageRoute _slideRoute(Widget page) => PageRouteBuilder(
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, anim, secondaryAnimation, child) =>
          SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(1, 0),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOut)),
        child: child,
      ),
      transitionDuration: const Duration(milliseconds: 300),
    );

// ── Result Sheet ───────────────────────────────────────────────────────────────

class _ResultSheet extends StatelessWidget {
  final Valuation valuation;
  final SettingsProvider settings;
  final VoidCallback onNewValuation;

  const _ResultSheet({
    required this.valuation,
    required this.settings,
    required this.onNewValuation,
  });

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat('#,##0.00', 'en_IN');
    final cs = Theme.of(context).colorScheme;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      maxChildSize: 0.95,
      builder: (_, ctrl) => SingleChildScrollView(
        controller: ctrl,
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: cs.outline,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Success badge
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppTheme.cardGreen.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      Icon(Icons.check_circle_rounded,
                          size: 14, color: AppTheme.cardGreen),
                      SizedBox(width: 6),
                      Text(
                        'Saved',
                        style: TextStyle(
                          color: AppTheme.cardGreen,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            Text(
              'Valuation Saved!',
              style: TextStyle(
                color: cs.onSurface,
                fontSize: 28,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
                height: 1.2,
              ),
            ),
            if (valuation.customerName.isNotEmpty)
              Text(
                valuation.customerName,
                style: TextStyle(
                    color: cs.onSurface.withValues(alpha: 0.5), fontSize: 14),
              ),
            const SizedBox(height: 24),

            // Grand total highlight
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppTheme.accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
                border:
                    Border.all(color: AppTheme.accent.withValues(alpha: 0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'GRAND TOTAL',
                    style: TextStyle(
                      color: AppTheme.accent,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '₹${fmt.format(valuation.grandTotal)}',
                      style: const TextStyle(
                        color: AppTheme.accent,
                        fontSize: 40,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -1.5,
                        height: 1.0,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

              // Detail rows
              Container(
                decoration: BoxDecoration(
                  color: cs.surface,
                  borderRadius: BorderRadius.circular(16),
                ),
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _row(context, 'Net Weight',
                        '${valuation.netTotal.toStringAsFixed(3)} g'),
                    _divider(cs),
                    _row(context, 'Gold Rate',
                        '₹${fmt.format(valuation.goldRate)}/g'),
                    _divider(cs),
                    _row(context, 'Gold Value',
                        '₹${fmt.format(valuation.items.fold(0.0, (s, i) => s + i.goldValue))}'),
                    if (valuation.items.any((i) => i.diamondValue > 0)) ...[
                      _divider(cs),
                      _row(context, 'Diamond Value',
                          '₹${fmt.format(valuation.items.fold(0.0, (s, i) => s + i.diamondValue))}',
                          highlight: true),
                    ],
                    _divider(cs),
                    _row(context, 'Appraised Value',
                        '₹${fmt.format(valuation.items.fold(0.0, (s, i) => s + i.appraisedValue))}'),
                    _divider(cs),
                    _row(context, 'GST (${valuation.taxPercent}%)',
                        '₹${fmt.format(valuation.taxAmount)}'),
                  ],
                ),
              ),
            const SizedBox(height: 24),

            // Action buttons — row 1: PDF
              Row(
                children: [
                  Expanded(
                    child: _PressableButton(
                      onTap: () async {
                        await PdfService.previewPdf(
                            context, valuation, settings.shopSettings);
                      },
                      color: cs.outline,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.picture_as_pdf_rounded,
                              size: 16, color: cs.onSurface),
                          const SizedBox(width: 6),
                          Text(
                            'View PDF',
                            style: TextStyle(
                              color: cs.onSurface,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              height: 1.0,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _PressableButton(
                      onTap: () async {
                        await PdfService.sharePdf(
                            context, valuation, settings.shopSettings);
                      },
                      color: AppTheme.accent,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Icon(Icons.share_rounded,
                              size: 16, color: AppTheme.textOnLight),
                          SizedBox(width: 6),
                          Text(
                            'Share PDF',
                            style: TextStyle(
                              color: AppTheme.textOnLight,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              height: 1.0,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // Action buttons — row 2: Excel
              SizedBox(
                width: double.infinity,
                child: _PressableButton(
                  onTap: () async {
                    await PdfService.shareExcel(
                        context, valuation, settings.shopSettings);
                  },
                  color: const Color(0xFF1D6F42),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      Icon(Icons.table_chart_rounded,
                          size: 16, color: Colors.white),
                      SizedBox(width: 6),
                      Text(
                        'Export Excel',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          height: 1.0,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                    onNewValuation();
                  },
                child: Text(
                  'New Valuation',
                  style: TextStyle(
                      color: cs.onSurface.withValues(alpha: 0.5),
                      fontSize: 14),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(BuildContext context, String label, String value,
      {bool highlight = false}) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: TextStyle(
                  color: highlight
                      ? AppTheme.accent.withValues(alpha: 0.8)
                      : cs.onSurface.withValues(alpha: 0.5),
                  fontSize: 13)),
          Text(value,
              style: TextStyle(
                color: highlight ? AppTheme.accent : cs.onSurface,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              )),
        ],
      ),
    );
  }

  Widget _divider(ColorScheme cs) =>
      Divider(color: cs.outline, height: 1, thickness: 1);
}
