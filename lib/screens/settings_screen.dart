import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../app_theme.dart';
import '../models/shop_settings.dart';
import '../providers/auth_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/valuation_provider.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _shopNameCtrl = TextEditingController();
  final _shopAddressCtrl = TextEditingController();
  final _shopPhoneCtrl = TextEditingController();
  final _shopGstinCtrl = TextEditingController();
  final _taxCtrl = TextEditingController();
  final _newRateCtrl = TextEditingController();
  final _newDiamondRateCtrl = TextEditingController();
  String _selectedKarat = '22k';
  String _selectedNewRateKarat = '22k';

  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _init());
  }

  void _init() {
    final sp = context.read<SettingsProvider>();
    final s = sp.shopSettings;
    if (s != null) {
      _shopNameCtrl.text = s.shopName;
      _shopAddressCtrl.text = s.shopAddress;
      _shopPhoneCtrl.text = s.shopPhone;
      _shopGstinCtrl.text = s.shopGstin;
      _taxCtrl.text = s.taxPercent.toStringAsFixed(1);
      _selectedKarat = s.defaultKarat;
    }
    setState(() => _initialized = true);
  }

  @override
  void dispose() {
    _shopNameCtrl.dispose();
    _shopAddressCtrl.dispose();
    _shopPhoneCtrl.dispose();
    _shopGstinCtrl.dispose();
    _taxCtrl.dispose();
    _newRateCtrl.dispose();
    _newDiamondRateCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final sp = context.read<SettingsProvider>();
    final vp = context.read<ValuationProvider>();

    final current = sp.shopSettings ??
        ShopSettings(id: const Uuid().v4(), shopName: 'My Gold Shop');
    final updated = current.copyWith(
      shopName: _shopNameCtrl.text.trim().isEmpty
          ? 'My Gold Shop'
          : _shopNameCtrl.text.trim(),
      shopAddress: _shopAddressCtrl.text.trim(),
      shopPhone: _shopPhoneCtrl.text.trim(),
      shopGstin: _shopGstinCtrl.text.trim(),
      taxPercent: double.tryParse(_taxCtrl.text) ?? 3.0,
      defaultKarat: _selectedKarat,
    );

    final ok = await sp.saveShopSettings(updated);
    if (!mounted) return;

    if (ok) {
      vp.setTaxPercent(updated.taxPercent);
      vp.setGoldKarat(updated.defaultKarat);
      vp.setGoldRate(sp.activeRate);
      _showSnack('Settings saved!', success: true);
    } else {
      _showSnack(sp.saveError ?? 'Failed to save. Please try again.',
          success: false, onRetry: _save);
    }
  }

  Future<void> _addRate() async {
    final rate = double.tryParse(_newRateCtrl.text);
    if (rate == null || rate <= 0) {
      _showSnack('Please enter a valid rate.', success: false);
      return;
    }
    final ok = await context.read<SettingsProvider>().addRate(_selectedNewRateKarat, rate);
    _newRateCtrl.clear();
    if (!mounted) return;
    if (ok) {
      _showSnack('Rate updated!', success: true);
    } else {
      final sp = context.read<SettingsProvider>();
      _showSnack(sp.saveError ?? 'Failed to update rate. Please try again.',
          success: false, onRetry: _addRate);
    }
  }

  Future<void> _addDiamondRate() async {
    final rate = double.tryParse(_newDiamondRateCtrl.text);
    if (rate == null || rate <= 0) {
      _showSnack('Please enter a valid diamond rate.', success: false);
      return;
    }
    final sp = context.read<SettingsProvider>();
    final ok = await sp.addDiamondRate(rate);
    _newDiamondRateCtrl.clear();
    if (!mounted) return;
    if (ok) {
      context.read<ValuationProvider>().setDiamondRate(sp.activeDiamondRate);
      _showSnack('Diamond rate updated!', success: true);
    } else {
      _showSnack(sp.saveError ?? 'Failed to update diamond rate. Please try again.',
          success: false, onRetry: _addDiamondRate);
    }
  }

  Future<void> _pickLogo() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 85,
    );
    if (file == null || !mounted) return;

    final bytes = await file.readAsBytes();
    if (!mounted) return;

    final sp = context.read<SettingsProvider>();
    final url = await sp.uploadLogoBytes(bytes);

    if (!mounted) return;
    if (url != null) {
      final current = sp.shopSettings ??
          ShopSettings(id: const Uuid().v4(), shopName: 'My Gold Shop');
      final ok = await sp.saveShopSettings(current.copyWith(logoUrl: url));
      if (mounted) {
        if (ok) {
          _showSnack('Logo uploaded!', success: true);
        } else {
          _showSnack(sp.saveError ?? 'Failed to save logo. Please try again.',
              success: false, onRetry: _pickLogo);
        }
      }
    } else if (sp.uploadError != null) {
      _showSnack(sp.uploadError!, success: false, onRetry: _pickLogo);
    }
  }

  void _showSnack(String msg, {required bool success, VoidCallback? onRetry}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: success ? AppTheme.cardGreen : AppTheme.cardRed,
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: success ? 3 : 6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        action: (!success && onRetry != null)
            ? SnackBarAction(
                label: 'Retry',
                textColor: Colors.white,
                onPressed: onRetry,
              )
            : null,
      ),
    );
  }

  void _showChangeCredentials() {
    final cs = Theme.of(context).colorScheme;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: cs.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      builder: (_) => const _ChangeCredentialsSheet(),
    );
  }

  void _confirmLogout() {
    final cs = Theme.of(context).colorScheme;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: cs.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          'Sign Out',
          style: TextStyle(
            color: cs.onSurface,
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
        content: Text(
          'Are you sure you want to sign out?',
          style: TextStyle(color: cs.onSurface.withValues(alpha: 0.5)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel',
                style:
                    TextStyle(color: cs.onSurface.withValues(alpha: 0.5))),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              context.read<AuthProvider>().logout();
            },
            child: const Text('Sign Out',
                style: TextStyle(
                    color: AppTheme.cardRed, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final bg = Theme.of(context).scaffoldBackgroundColor;
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        elevation: 0,
        leading: BackButton(color: cs.onSurface),
        title: Text(
          'Settings',
          style: TextStyle(
            color: cs.onSurface,
            fontSize: 28,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.5,
            height: 1.2,
          ),
        ),
        actions: [
          Consumer<SettingsProvider>(
            builder: (context, sp, _) => TextButton(
              onPressed: sp.isSaving ? null : _save,
              child: sp.isSaving
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: cs.primary),
                    )
                  : const Text(
                      'Save',
                      style: TextStyle(
                          color: AppTheme.accent, fontWeight: FontWeight.w700),
                    ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: !_initialized
          ? Center(child: CircularProgressIndicator(color: cs.primary))
          : Consumer<SettingsProvider>(
              builder: (context, sp, _) {
                // Show retry screen if initial load failed
                if (sp.error != null && sp.shopSettings == null) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.error_outline_rounded,
                              color: AppTheme.cardRed, size: 48),
                          const SizedBox(height: 12),
                          Text(
                            sp.error!,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: cs.onSurface.withValues(alpha: 0.6)),
                          ),
                          const SizedBox(height: 20),
                          _PressableButton(
                            onTap: () async {
                              await sp.load();
                              if (mounted) _init();
                            },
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
                    ),
                  );
                }
                return ListView(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 40),
                children: [
                  // ── Appearance ─────────────────────────────────────────
                  _sectionLabel(context, 'Appearance'),
                  const SizedBox(height: 12),
                  _themeToggle(context, sp),
                  const SizedBox(height: 32),

                  // ── Account ────────────────────────────────────────────
                  _sectionLabel(context, 'Account'),
                  const SizedBox(height: 12),
                  _accountCard(context, auth),
                  const SizedBox(height: 32),

                  // ── Shop Info ──────────────────────────────────────────
                  _sectionLabel(context, 'Shop Information'),
                  const SizedBox(height: 12),
                  _logoTile(context, sp),
                  const SizedBox(height: 12),
                  _field(context, _shopNameCtrl, 'Shop Name',
                      capitalization: TextCapitalization.words),
                  const SizedBox(height: 12),
                  _field(context, _shopAddressCtrl, 'Address',
                      maxLines: 2,
                      capitalization: TextCapitalization.sentences),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _field(context, _shopPhoneCtrl, 'Phone',
                            keyboardType: TextInputType.phone,
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                  RegExp(r'[\d\+\-\s\(\)]'))
                            ]),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _field(context, _shopGstinCtrl, 'GSTIN',
                            capitalization: TextCapitalization.characters,
                            maxLength: 15),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),

                  // ── Valuation Defaults ─────────────────────────────────
                  _sectionLabel(context, 'Default Valuation Settings'),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _field(context, _taxCtrl, 'Default GST %',
                            suffixText: '%',
                            keyboardType:
                                const TextInputType.numberWithOptions(
                                    decimal: true),
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                  RegExp(r'^\d*\.?\d*'))
                            ]),
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: _karatDropdown(context)),
                    ],
                  ),
                  const SizedBox(height: 32),

                  // ── Gold Rate ──────────────────────────────────────────
                  _sectionLabel(context, 'Update Gold Rate'),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: _field(context, _newRateCtrl, 'Rate per gram',
                            prefixText: '₹ ',
                            keyboardType:
                                const TextInputType.numberWithOptions(
                                    decimal: true),
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                  RegExp(r'^\d*\.?\d*'))
                            ]),
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: _rateKaratDropdown(context)),
                      const SizedBox(width: 12),
                        _PressableButton(
                          onTap: sp.isAddingRate ? null : _addRate,
                          color: sp.isAddingRate
                              ? AppTheme.accent.withValues(alpha: 0.5)
                              : AppTheme.accent,
                          width: 60,
                          child: sp.isAddingRate
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppTheme.textOnLight),
                                )
                              : const Text(
                                  'Set',
                                  style: TextStyle(
                                    color: AppTheme.textOnLight,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    height: 1.0,
                                  ),
                                ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                    if (sp.rateHistory.isNotEmpty) ...[
                      _sectionLabel(context, 'Rate History'),
                      const SizedBox(height: 8),
                      Container(
                        decoration: BoxDecoration(
                          color: cs.surface,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Column(
                          children: sp.rateHistory
                              .take(10)
                              .toList()
                              .asMap()
                              .entries
                              .map((e) => Column(
                                    children: [
                                      _rateRow(context, e.value),
                                      if (e.key <
                                          sp.rateHistory.take(10).length - 1)
                                        Divider(
                                            color: cs.outline,
                                            height: 1,
                                            indent: 16,
                                            endIndent: 16),
                                    ],
                                  ))
                              .toList(),
                        ),
                      ),
                    ],
                    const SizedBox(height: 32),

                    // ── Diamond Rate ───────────────────────────────────────
                    _sectionLabel(context, 'Update Diamond Rate'),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _field(
                            context,
                            _newDiamondRateCtrl,
                            'Rate per carat',
                            prefixText: '₹ ',
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                  RegExp(r'^\d*\.?\d*'))
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        _PressableButton(
                          onTap: sp.isAddingDiamondRate ? null : _addDiamondRate,
                          color: sp.isAddingDiamondRate
                              ? AppTheme.accent.withValues(alpha: 0.5)
                              : AppTheme.accent,
                          width: 60,
                          child: sp.isAddingDiamondRate
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppTheme.textOnLight),
                                )
                              : const Text(
                                  'Set',
                                  style: TextStyle(
                                    color: AppTheme.textOnLight,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    height: 1.0,
                                  ),
                                ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (sp.diamondRateHistory.isNotEmpty) ...[
                      _sectionLabel(context, 'Diamond Rate History'),
                      const SizedBox(height: 8),
                      Container(
                        decoration: BoxDecoration(
                          color: cs.surface,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Column(
                          children: sp.diamondRateHistory
                              .take(10)
                              .toList()
                              .asMap()
                              .entries
                              .map((e) => Column(
                                    children: [
                                      _diamondRateRow(context, e.value, e.key == 0),
                                      if (e.key <
                                          sp.diamondRateHistory.take(10).length - 1)
                                        Divider(
                                            color: cs.outline,
                                            height: 1,
                                            indent: 16,
                                            endIndent: 16),
                                    ],
                                  ))
                              .toList(),
                        ),
                      ),
                    ],
                  ],
                );
            },
          ),
    );
  }

  // ── Section label ──────────────────────────────────────────────────────────

  Widget _sectionLabel(BuildContext context, String title) => Text(
        title.toUpperCase(),
        style: const TextStyle(
          color: AppTheme.accent,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
        ),
      );

  // ── Theme toggle ───────────────────────────────────────────────────────────

  Widget _themeToggle(BuildContext context, SettingsProvider sp) {
    final cs = Theme.of(context).colorScheme;
    final current = sp.themeMode;
    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      padding: const EdgeInsets.all(4),
      child: Row(
        children: [
          _themeOption(
            context: context,
            label: 'Dark',
            icon: Icons.dark_mode_rounded,
            mode: ThemeMode.dark,
            current: current,
            onTap: () => sp.setThemeMode(ThemeMode.dark),
          ),
          _themeOption(
            context: context,
            label: 'Light',
            icon: Icons.light_mode_rounded,
            mode: ThemeMode.light,
            current: current,
            onTap: () => sp.setThemeMode(ThemeMode.light),
          ),
          _themeOption(
            context: context,
            label: 'System',
            icon: Icons.brightness_auto_rounded,
            mode: ThemeMode.system,
            current: current,
            onTap: () => sp.setThemeMode(ThemeMode.system),
          ),
        ],
      ),
    );
  }

  Widget _themeOption({
    required BuildContext context,
    required String label,
    required IconData icon,
    required ThemeMode mode,
    required ThemeMode current,
    required VoidCallback onTap,
  }) {
    final cs = Theme.of(context).colorScheme;
    final selected = current == mode;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: selected ? AppTheme.accent : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 20,
                color: selected
                    ? AppTheme.textOnLight
                    : cs.onSurface.withValues(alpha: 0.5),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected
                      ? AppTheme.textOnLight
                      : cs.onSurface.withValues(alpha: 0.5),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Account card ───────────────────────────────────────────────────────────

  Widget _accountCard(BuildContext context, AuthProvider auth) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppTheme.accent.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.person_rounded,
                      color: AppTheme.accent, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        auth.admin,
                        style: TextStyle(
                          color: cs.onSurface,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'Admin',
                        style: TextStyle(
                          color: cs.onSurface.withValues(alpha: 0.5),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.cardGreen.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Text(
                    'Active',
                    style: TextStyle(
                      color: AppTheme.cardGreen,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      height: 1.0,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: cs.outline, indent: 16, endIndent: 16),
          _accountTile(
            context: context,
            icon: Icons.key_rounded,
            label: 'Change Admin & Password',
            onTap: _showChangeCredentials,
          ),
          Divider(height: 1, color: cs.outline, indent: 16, endIndent: 16),
          _accountTile(
            context: context,
            icon: Icons.logout_rounded,
            label: 'Sign Out',
            destructive: true,
            onTap: _confirmLogout,
          ),
        ],
      ),
    );
  }

  Widget _accountTile({
    required BuildContext context,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool destructive = false,
  }) {
    final cs = Theme.of(context).colorScheme;
    final color = destructive ? AppTheme.cardRed : cs.onSurface;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (!destructive)
              Icon(Icons.chevron_right_rounded,
                  size: 20, color: cs.onSurface.withValues(alpha: 0.4)),
          ],
        ),
      ),
    );
  }

  // ── Logo tile ──────────────────────────────────────────────────────────────

  Widget _logoTile(BuildContext context, SettingsProvider sp) {
    final cs = Theme.of(context).colorScheme;
    final logoUrl = sp.shopSettings?.logoUrl;
    return InkWell(
      onTap: sp.isUploadingLogo ? null : _pickLogo,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        height: 110,
        decoration: BoxDecoration(
          color: cs.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.fromBorderSide(BorderSide(color: cs.outline)),
        ),
        child: sp.isUploadingLogo
            ? Center(child: CircularProgressIndicator(color: cs.primary))
            : logoUrl != null && logoUrl.isNotEmpty
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(19),
                    child: Image.network(
                      logoUrl,
                      fit: BoxFit.contain,
                      loadingBuilder: (_, child, progress) => progress == null
                          ? child
                          : Center(
                              child: CircularProgressIndicator(
                                  color: cs.primary)),
                      errorBuilder: (context, error, stackTrace) =>
                          _logoPlaceholder(context),
                    ),
                  )
                : _logoPlaceholder(context),
      ),
    );
  }

  Widget _logoPlaceholder(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.add_photo_alternate_rounded,
            color: cs.onSurface.withValues(alpha: 0.4), size: 32),
        const SizedBox(height: 6),
        Text(
          'Tap to upload shop logo',
          style: TextStyle(
              color: cs.onSurface.withValues(alpha: 0.4), fontSize: 12),
        ),
      ],
    );
  }

  // ── Input field ────────────────────────────────────────────────────────────

  Widget _field(
    BuildContext context,
    TextEditingController ctrl,
    String label, {
    TextCapitalization capitalization = TextCapitalization.none,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    String? prefixText,
    String? suffixText,
    int maxLines = 1,
    int? maxLength,
  }) {
    final cs = Theme.of(context).colorScheme;
    return TextField(
      controller: ctrl,
      style: TextStyle(color: cs.onSurface, fontSize: 16),
      decoration: InputDecoration(
        labelText: label,
        labelStyle:
            TextStyle(color: cs.onSurface.withValues(alpha: 0.5), fontSize: 14),
        prefixText: prefixText,
        prefixStyle: TextStyle(color: cs.onSurface.withValues(alpha: 0.5)),
        suffixText: suffixText,
        suffixStyle: TextStyle(color: cs.onSurface.withValues(alpha: 0.5)),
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
        counterText: '',
      ),
      textCapitalization: capitalization,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      maxLines: maxLines,
      maxLength: maxLength,
    );
  }

  // ── Karat dropdowns ────────────────────────────────────────────────────────

  Widget _karatDropdown(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.fromBorderSide(BorderSide(color: cs.outline)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedKarat,
          dropdownColor: cs.surface,
          style: TextStyle(color: cs.onSurface, fontSize: 14),
          icon: Icon(Icons.keyboard_arrow_down_rounded,
              color: cs.onSurface.withValues(alpha: 0.5), size: 18),
          items: kKarats
              .map((k) => DropdownMenuItem(value: k, child: Text(k)))
              .toList(),
          onChanged: (v) => setState(() => _selectedKarat = v!),
        ),
      ),
    );
  }

  Widget _rateKaratDropdown(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.fromBorderSide(BorderSide(color: cs.outline)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedNewRateKarat,
          dropdownColor: cs.surface,
          style: TextStyle(color: cs.onSurface, fontSize: 14),
          icon: Icon(Icons.keyboard_arrow_down_rounded,
              color: cs.onSurface.withValues(alpha: 0.5), size: 18),
          items: kKarats
              .map((k) => DropdownMenuItem(value: k, child: Text(k)))
              .toList(),
          onChanged: (v) => setState(() => _selectedNewRateKarat = v!),
        ),
      ),
    );
  }

  // ── Rate rows ──────────────────────────────────────────────────────────────

  Widget _diamondRateRow(BuildContext context, DiamondRateSetting r, bool isLatest) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: isLatest
                  ? AppTheme.accent.withValues(alpha: 0.15)
                  : cs.outline.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isLatest ? AppTheme.accent : cs.outline,
              ),
            ),
            child: Text(
              'Diamond',
              style: TextStyle(
                color: isLatest
                    ? AppTheme.accent
                    : cs.onSurface.withValues(alpha: 0.5),
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              '₹${r.ratePerCarat.toStringAsFixed(2)}/ct',
              style: TextStyle(
                color: isLatest
                    ? cs.onSurface
                    : cs.onSurface.withValues(alpha: 0.5),
                fontWeight: isLatest ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ),
          Text(
            '${r.setAt.day}/${r.setAt.month}/${r.setAt.year}',
            style: TextStyle(
                color: cs.onSurface.withValues(alpha: 0.4), fontSize: 11),
          ),
          if (isLatest)
            const Padding(
              padding: EdgeInsets.only(left: 8),
              child: Icon(Icons.check_circle_rounded,
                  color: AppTheme.cardGreen, size: 16),
            ),
        ],
      ),
    );
  }

  Widget _rateRow(BuildContext context, RateSetting r) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: r.isActive
                  ? AppTheme.accent.withValues(alpha: 0.15)
                  : cs.outline.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: r.isActive ? AppTheme.accent : cs.outline,
              ),
            ),
            child: Text(
              r.karat,
              style: TextStyle(
                color: r.isActive
                    ? AppTheme.accent
                    : cs.onSurface.withValues(alpha: 0.5),
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              '₹${r.ratePerGram.toStringAsFixed(2)}/g',
              style: TextStyle(
                color: r.isActive
                    ? cs.onSurface
                    : cs.onSurface.withValues(alpha: 0.5),
                fontWeight:
                    r.isActive ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ),
          Text(
            '${r.createdAt.day}/${r.createdAt.month}/${r.createdAt.year}',
            style: TextStyle(
                color: cs.onSurface.withValues(alpha: 0.4), fontSize: 11),
          ),
          if (r.isActive)
            const Padding(
              padding: EdgeInsets.only(left: 8),
              child: Icon(Icons.check_circle_rounded,
                  color: AppTheme.cardGreen, size: 16),
            ),
        ],
      ),
    );
  }
}

// ── Pressable button ────────────────────────────────────────────────────────────

class _PressableButton extends StatefulWidget {
  final VoidCallback? onTap;
  final Color color;
  final Widget child;
  final double? width;

  const _PressableButton({
    required this.onTap,
    required this.color,
    required this.child,
    this.width,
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
          width: widget.width,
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

// ── Change Credentials Sheet ──────────────────────────────────────────────────

class _ChangeCredentialsSheet extends StatefulWidget {
  const _ChangeCredentialsSheet();

  @override
  State<_ChangeCredentialsSheet> createState() =>
      _ChangeCredentialsSheetState();
}

class _ChangeCredentialsSheetState extends State<_ChangeCredentialsSheet> {
  final _currentPassCtrl = TextEditingController();
  final _newAdminCtrl = TextEditingController();
  final _newPassCtrl = TextEditingController();
  final _confirmPassCtrl = TextEditingController();

  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  bool _saving = false;
  String? _error;
  bool _success = false;

  @override
  void dispose() {
    _currentPassCtrl.dispose();
    _newAdminCtrl.dispose();
    _newPassCtrl.dispose();
    _confirmPassCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    if (_newPassCtrl.text != _confirmPassCtrl.text) {
      setState(() => _error = 'New passwords do not match.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });

    final auth = context.read<AuthProvider>();
    final err = await auth.changeCredentials(
      currentPassword: _currentPassCtrl.text,
      newAdmin: _newAdminCtrl.text.isEmpty ? auth.admin : _newAdminCtrl.text,
      newPassword: _newPassCtrl.text.isEmpty
          ? _currentPassCtrl.text
          : _newPassCtrl.text,
    );

    if (!mounted) return;
    if (err != null) {
      setState(() {
        _error = err;
        _saving = false;
      });
    } else {
      setState(() {
        _success = true;
        _saving = false;
      });
      await Future.delayed(const Duration(milliseconds: 1200));
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final bg = Theme.of(context).scaffoldBackgroundColor;
    final auth = context.watch<AuthProvider>();

    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 36),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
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
            const SizedBox(height: 24),

            Text(
              'Change Admin & Password',
              style: TextStyle(
                color: cs.onSurface,
                fontSize: 20,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Current admin: ${auth.admin}',
              style: TextStyle(
                  color: cs.onSurface.withValues(alpha: 0.5), fontSize: 13),
            ),
            const SizedBox(height: 24),

            const Text(
              'VERIFY IDENTITY',
              style: TextStyle(
                color: AppTheme.accent,
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 8),
            _passField(
              context: context,
              bg: bg,
              cs: cs,
              ctrl: _currentPassCtrl,
              label: 'Current Password *',
              obscure: _obscureCurrent,
              onToggle: () =>
                  setState(() => _obscureCurrent = !_obscureCurrent),
            ),
            const SizedBox(height: 24),

            const Text(
              'NEW CREDENTIALS (LEAVE BLANK TO KEEP CURRENT)',
              style: TextStyle(
                color: AppTheme.accent,
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _newAdminCtrl,
              style: TextStyle(color: cs.onSurface, fontSize: 16),
              decoration: InputDecoration(
                labelText: 'New Admin Username',
                hintText: auth.admin,
                labelStyle: TextStyle(
                    color: cs.onSurface.withValues(alpha: 0.5), fontSize: 14),
                hintStyle: TextStyle(
                    color: cs.onSurface.withValues(alpha: 0.4), fontSize: 14),
                prefixIcon: Icon(Icons.person_outline_rounded,
                    color: cs.onSurface.withValues(alpha: 0.5), size: 20),
                filled: true,
                fillColor: bg,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide:
                      const BorderSide(color: AppTheme.accent, width: 1.5),
                ),
                contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 16),
              ),
              autocorrect: false,
              enableSuggestions: false,
            ),
            const SizedBox(height: 12),
            _passField(
              context: context,
              bg: bg,
              cs: cs,
              ctrl: _newPassCtrl,
              label: 'New Password',
              obscure: _obscureNew,
              onToggle: () => setState(() => _obscureNew = !_obscureNew),
            ),
            const SizedBox(height: 12),
            _passField(
              context: context,
              bg: bg,
              cs: cs,
              ctrl: _confirmPassCtrl,
              label: 'Confirm New Password',
              obscure: _obscureConfirm,
              onToggle: () =>
                  setState(() => _obscureConfirm = !_obscureConfirm),
              onSubmit: (_) => _submit(),
            ),

            if (_error != null) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  const Icon(Icons.error_outline_rounded,
                      size: 15, color: AppTheme.cardRed),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _error!,
                      style: const TextStyle(
                          color: AppTheme.cardRed, fontSize: 13),
                    ),
                  ),
                ],
              ),
            ],

            if (_success) ...[
              const SizedBox(height: 14),
              Row(
                children: const [
                  Icon(Icons.check_circle_rounded,
                      size: 15, color: AppTheme.cardGreen),
                  SizedBox(width: 6),
                  Text(
                    'Credentials updated successfully!',
                    style:
                        TextStyle(color: AppTheme.cardGreen, fontSize: 13),
                  ),
                ],
              ),
            ],

            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              height: 52,
              child: GestureDetector(
                onTap: _saving || _success ? null : _submit,
                child: Container(
                  decoration: BoxDecoration(
                    color: AppTheme.accent,
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Center(
                    child: _saving
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: AppTheme.textOnLight),
                          )
                        : const Text(
                            'Save Changes',
                            style: TextStyle(
                              color: AppTheme.textOnLight,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              height: 1.0,
                            ),
                          ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _passField({
    required BuildContext context,
    required Color bg,
    required ColorScheme cs,
    required TextEditingController ctrl,
    required String label,
    required bool obscure,
    required VoidCallback onToggle,
    void Function(String)? onSubmit,
  }) {
    return TextField(
      controller: ctrl,
      obscureText: obscure,
      style: TextStyle(color: cs.onSurface, fontSize: 16),
      decoration: InputDecoration(
        labelText: label,
        labelStyle:
            TextStyle(color: cs.onSurface.withValues(alpha: 0.5), fontSize: 14),
        prefixIcon: Icon(Icons.lock_outline_rounded,
            color: cs.onSurface.withValues(alpha: 0.5), size: 20),
        suffixIcon: IconButton(
          icon: Icon(
            obscure ? Icons.visibility_off_rounded : Icons.visibility_rounded,
            size: 20,
            color: cs.onSurface.withValues(alpha: 0.5),
          ),
          onPressed: onToggle,
        ),
        filled: true,
        fillColor: bg,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppTheme.accent, width: 1.5),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
      textInputAction:
          onSubmit != null ? TextInputAction.done : TextInputAction.next,
      onSubmitted: onSubmit,
    );
  }
}
