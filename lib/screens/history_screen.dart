import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../app_theme.dart';
import '../models/valuation.dart';
import '../providers/valuation_provider.dart';
import '../providers/settings_provider.dart';
import '../repositories/valuation_repository.dart';
import '../services/pdf_service.dart';
import 'valuation_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _searchCtrl = TextEditingController();
  final _debounce = ValueNotifier<String>('');
  final _scrollCtrl = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ValuationProvider>().fetchHistory();
    });
    _searchCtrl.addListener(_onSearchChanged);
    _scrollCtrl.addListener(_onScroll);
  }

  void _onScroll() {
    if (_scrollCtrl.position.pixels >=
        _scrollCtrl.position.maxScrollExtent - 200) {
      context.read<ValuationProvider>().fetchMore();
    }
  }

  void _onSearchChanged() {
    setState(() {}); // rebuild to show/hide clear button
    _debounce.value = _searchCtrl.text;
    Future.delayed(const Duration(milliseconds: 400), () {
      if (!mounted) return;
      if (_debounce.value == _searchCtrl.text) {
        final q = _searchCtrl.text.trim();
        context
            .read<ValuationProvider>()
            .fetchHistory(search: q.isEmpty ? null : q);
      }
    });
  }

  @override
  void dispose() {
    _searchCtrl.removeListener(_onSearchChanged);
    _scrollCtrl.removeListener(_onScroll);
    _searchCtrl.dispose();
    _debounce.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final bg = Theme.of(context).scaffoldBackgroundColor;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        elevation: 0,
        leading: BackButton(color: cs.onSurface),
        title: Text(
          'History',
          style: TextStyle(
            color: cs.onSurface,
            fontSize: 28,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.5,
            height: 1.2,
          ),
        ),
      ),
      body: Column(
        children: [
          // ── Search bar ───────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 12),
            child: TextField(
              controller: _searchCtrl,
              style: TextStyle(color: cs.onSurface, fontSize: 16),
              decoration: InputDecoration(
                hintText: 'Search customer name or phone...',
                hintStyle: TextStyle(
                    color: cs.onSurface.withValues(alpha: 0.4), fontSize: 14),
                prefixIcon: Icon(Icons.search_rounded,
                    color: cs.onSurface.withValues(alpha: 0.4), size: 20),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: Icon(Icons.clear_rounded,
                            color: cs.onSurface.withValues(alpha: 0.4),
                            size: 18),
                        onPressed: () {
                          _searchCtrl.clear();
                          context.read<ValuationProvider>().fetchHistory();
                        },
                      )
                    : null,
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
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              ),
            ),
          ),

          // ── List ─────────────────────────────────────────────────────────
          Expanded(
            child: Consumer<ValuationProvider>(
              builder: (context, vp, _) {
                if (vp.isLoading) {
                  return Center(
                    child: CircularProgressIndicator(color: cs.primary),
                  );
                }
                if (vp.error != null) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.error_outline_rounded,
                            color: AppTheme.cardRed, size: 48),
                        const SizedBox(height: 12),
                        Text(vp.error!,
                            style: TextStyle(
                                color: cs.onSurface.withValues(alpha: 0.5))),
                        const SizedBox(height: 16),
                        _PressableButton(
                          onTap: () => vp.fetchHistory(),
                          color: AppTheme.accent,
                          child: const Text(
                            'Retry',
                            style: TextStyle(
                              color: AppTheme.textOnLight,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }
                if (vp.history.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            color: cs.surface,
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: Icon(Icons.inventory_2_rounded,
                              color: cs.onSurface.withValues(alpha: 0.4),
                              size: 36),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No valuations yet',
                          style: TextStyle(
                            color: cs.onSurface,
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Saved valuations will appear here.',
                          style: TextStyle(
                              color: cs.onSurface.withValues(alpha: 0.5),
                              fontSize: 14),
                        ),
                      ],
                    ),
                  );
                }
                  return RefreshIndicator(
                    color: AppTheme.accent,
                    backgroundColor: cs.surface,
                    onRefresh: () => vp.fetchHistory(
                        search: _searchCtrl.text.isEmpty
                            ? null
                            : _searchCtrl.text),
                    child: ListView.builder(
                      controller: _scrollCtrl,
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
                      itemCount: vp.history.length + (vp.hasMore ? 1 : 0),
                      itemBuilder: (ctx, i) {
                        if (i == vp.history.length) {
                          // Load-more spinner at the bottom
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 20),
                            child: Center(
                              child: CircularProgressIndicator(
                                color: cs.primary,
                                strokeWidth: 2,
                              ),
                            ),
                          );
                        }
                        return _ValuationCard(
                          valuation: vp.history[i],
                          colorIndex: i,
                        );
                      },
                    ),
                  );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ── Valuation card ─────────────────────────────────────────────────────────────

class _ValuationCard extends StatefulWidget {
  final Valuation valuation;
  final int colorIndex;

  const _ValuationCard({
    required this.valuation,
    required this.colorIndex,
  });

  @override
  State<_ValuationCard> createState() => _ValuationCardState();
}

class _ValuationCardState extends State<_ValuationCard> {
  bool _pressed = false;

  Color get _cardColor => AppTheme
      .itemCardColors[widget.colorIndex % AppTheme.itemCardColors.length];

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat('#,##0.00', 'en_IN');
    final dateFmt = DateFormat('dd MMM yyyy, hh:mm a');
    final sp = context.read<SettingsProvider>();
    final v = widget.valuation;
    final cardColor = _cardColor;

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        _showDetail(context, sp);
      },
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
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Top row ───────────────────────────────────────────────
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          v.customerName.isEmpty ? 'Customer' : v.customerName,
                          style: const TextStyle(
                            color: AppTheme.textOnLight,
                            fontWeight: FontWeight.w700,
                            fontSize: 18,
                            height: 1.3,
                          ),
                        ),
                        if (v.customerPhone.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            v.customerPhone,
                            style: TextStyle(
                              color: AppTheme.textOnLight.withValues(alpha: 0.65),
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppTheme.textOnLight.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      v.goldKarat,
                      style: const TextStyle(
                        color: AppTheme.textOnLight,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        height: 1.0,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // ── Chips row ─────────────────────────────────────────────
              Row(
                children: [
                  _chip(Icons.scale_rounded,
                      '${v.netTotal.toStringAsFixed(3)} g'),
                  const SizedBox(width: 12),
                  _chip(Icons.inventory_2_rounded,
                      '${v.items.length} item${v.items.length == 1 ? '' : 's'}'),
                ],
              ),
              const SizedBox(height: 14),

              // ── Bottom row: grand total + date ────────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '₹${fmt.format(v.grandTotal)}',
                    style: const TextStyle(
                      color: AppTheme.textOnLight,
                      fontWeight: FontWeight.w700,
                      fontSize: 20,
                      letterSpacing: -0.5,
                      height: 1.0,
                    ),
                  ),
                  Text(
                    dateFmt.format(v.createdAt.toLocal()),
                    style: TextStyle(
                      color: AppTheme.textOnLight.withValues(alpha: 0.6),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chip(IconData icon, String label) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon,
              size: 13,
              color: AppTheme.textOnLight.withValues(alpha: 0.65)),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: AppTheme.textOnLight.withValues(alpha: 0.75),
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      );

  void _showDetail(BuildContext context, SettingsProvider sp) {
    final cs = Theme.of(context).colorScheme;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: cs.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      builder: (_) => _DetailSheet(
        valuation: widget.valuation,
        sp: sp,
      ),
    );
  }
}

// ── Detail bottom sheet ────────────────────────────────────────────────────────

class _DetailSheet extends StatelessWidget {
  final Valuation valuation;
  final SettingsProvider sp;

  const _DetailSheet({required this.valuation, required this.sp});

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat('#,##0.00', 'en_IN');
    final cs = Theme.of(context).colorScheme;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      maxChildSize: 0.95,
      builder: (_, ctrl) => ListView(
        controller: ctrl,
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 36),
        children: [
          // Handle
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
          const SizedBox(height: 20),

          // ── Header ────────────────────────────────────────────────────
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      valuation.customerName.isEmpty
                          ? 'Valuation'
                          : valuation.customerName,
                      style: TextStyle(
                        color: cs.onSurface,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                      ),
                    ),
                    if (valuation.customerPhone.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        valuation.customerPhone,
                        style: TextStyle(
                            color: cs.onSurface.withValues(alpha: 0.5),
                            fontSize: 13),
                      ),
                    ],
                  ],
                ),
              ),
              // Edit button
                _IconActionButton(
                      icon: Icons.edit_rounded,
                      color: AppTheme.accent,
                      onTap: () {
                        // Capture references BEFORE popping (context is deactivated after pop)
                        final nav = Navigator.of(context);
                        final repo = ValuationRepository();
                        final sharedVp = context.read<ValuationProvider>();
                        nav.pop(); // close detail sheet
                        nav.push(
                          PageRouteBuilder(
                            pageBuilder: (ctx, animation, secondaryAnimation) =>
                                ChangeNotifierProvider(
                              create: (_) => ValuationProvider(repo),
                              child: ValuationScreen(editValuation: valuation),
                            ),
                            transitionsBuilder:
                                (ctx, anim, secondaryAnimation, child) =>
                                    SlideTransition(
                              position: Tween<Offset>(
                                begin: const Offset(1, 0),
                                end: Offset.zero,
                              ).animate(CurvedAnimation(
                                  parent: anim, curve: Curves.easeOut)),
                              child: child,
                            ),
                            transitionDuration: const Duration(milliseconds: 300),
                          ),
                        ).then((_) {
                          sharedVp.fetchHistory();
                        });
                      },
                    ),
              const SizedBox(width: 8),
              // Delete button
              _IconActionButton(
                icon: Icons.delete_rounded,
                color: AppTheme.cardRed,
                onTap: () async {
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (_) => AlertDialog(
                      backgroundColor: cs.surface,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24)),
                      title: Text(
                        'Delete Valuation',
                        style: TextStyle(
                          color: cs.onSurface,
                          fontWeight: FontWeight.w700,
                          fontSize: 18,
                        ),
                      ),
                      content: Text(
                        'Are you sure you want to delete this valuation?',
                        style: TextStyle(
                            color: cs.onSurface.withValues(alpha: 0.5)),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: Text('Cancel',
                              style: TextStyle(
                                  color:
                                      cs.onSurface.withValues(alpha: 0.5))),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(context, true),
                          child: const Text(
                            'Delete',
                            style: TextStyle(
                              color: AppTheme.cardRed,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                  if (confirm == true && context.mounted) {
                    await context
                        .read<ValuationProvider>()
                        .deleteValuation(valuation.id);
                    if (context.mounted) Navigator.pop(context);
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 20),

          // ── Grand Total highlight ──────────────────────────────────────
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppTheme.accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                  color: AppTheme.accent.withValues(alpha: 0.3)),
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
          const SizedBox(height: 16),

          // ── Items ─────────────────────────────────────────────────────
          if (valuation.items.isNotEmpty) ...[
            const Text(
              'ITEMS',
              style: TextStyle(
                color: AppTheme.accent,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: cs.surface,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: valuation.items.asMap().entries.map((e) {
                  final item = e.value;
                  final isLast = e.key == valuation.items.length - 1;
                  return Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        child: Row(
                          children: [
                            Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: cs.outline,
                                borderRadius: BorderRadius.circular(50),
                              ),
                              child: Center(
                                child: Text(
                                  '${e.key + 1}',
                                  style: TextStyle(
                                    color: cs.onSurface
                                        .withValues(alpha: 0.6),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                item.description.isEmpty
                                    ? 'Item'
                                    : item.description,
                                style: TextStyle(
                                    color: cs.onSurface,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500),
                              ),
                            ),
                            Text(
                              '${item.grossWeight.toStringAsFixed(3)}g / ${item.netWeight.toStringAsFixed(3)}g',
                              style: TextStyle(
                                  color: cs.onSurface.withValues(alpha: 0.5),
                                  fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      if (!isLast)
                        Divider(
                            color: cs.outline,
                            height: 1,
                            indent: 16,
                            endIndent: 16),
                    ],
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 16),
          ],

          // ── Breakdown ─────────────────────────────────────────────────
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
                    '₹${fmt.format(valuation.goldRate)}/g (${valuation.goldKarat})'),
                _divider(cs),
                _row(context, 'Sub Total',
                    '₹${fmt.format(valuation.netTotal * valuation.goldRate)}'),
                _divider(cs),
                _row(context, 'GST (${valuation.taxPercent}%)',
                    '₹${fmt.format(valuation.taxAmount)}'),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // ── Action buttons ────────────────────────────────────────────
          Row(
            children: [
              Expanded(
                child: _PressableButton(
                  onTap: () =>
                      PdfService.previewPdf(context, valuation, sp.shopSettings),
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
                  onTap: () =>
                      PdfService.sharePdf(context, valuation, sp.shopSettings),
                  color: AppTheme.accent,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      Icon(Icons.share_rounded,
                          size: 16, color: AppTheme.textOnLight),
                      SizedBox(width: 6),
                      Text(
                        'Share',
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
        ],
      ),
    );
  }

  Widget _row(BuildContext context, String label, String value) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: TextStyle(
                  color: cs.onSurface.withValues(alpha: 0.5), fontSize: 13)),
          Text(value,
              style: TextStyle(
                color: cs.onSurface,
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

// ── Icon action button ─────────────────────────────────────────────────────────

class _IconActionButton extends StatefulWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _IconActionButton({
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  State<_IconActionButton> createState() => _IconActionButtonState();
}

class _IconActionButtonState extends State<_IconActionButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.92 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: widget.color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(widget.icon, color: widget.color, size: 20),
        ),
      ),
    );
  }
}

// ── Pressable button ───────────────────────────────────────────────────────────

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
