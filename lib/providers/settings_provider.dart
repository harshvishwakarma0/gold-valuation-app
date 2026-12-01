import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/shop_settings.dart';
import '../repositories/valuation_repository.dart';

// SharedPreferences keys
const _kShopSettings = 'cache_shop_settings';
const _kRateSettings = 'cache_rate_settings';
const _kDiamondRateSettings = 'cache_diamond_rate_settings';

class SettingsProvider extends ChangeNotifier {
  final ValuationRepository _repo;

  SettingsProvider(this._repo);

  ShopSettings? _shopSettings;
  List<RateSetting> _rateHistory = [];
  List<DiamondRateSetting> _diamondRateHistory = [];
  bool _isLoading = false;
  bool _isSaving = false;
  bool _isUploadingLogo = false;
  bool _isAddingRate = false;
  bool _isAddingDiamondRate = false;
  String? _error;
  String? _saveError;
  String? _uploadError;
  ThemeMode _themeMode = ThemeMode.system;

  ShopSettings? get shopSettings => _shopSettings;
  List<RateSetting> get rateHistory => List.unmodifiable(_rateHistory);
  List<DiamondRateSetting> get diamondRateHistory => List.unmodifiable(_diamondRateHistory);
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  bool get isUploadingLogo => _isUploadingLogo;
  bool get isAddingRate => _isAddingRate;
  bool get isAddingDiamondRate => _isAddingDiamondRate;
  String? get error => _error;
  String? get saveError => _saveError;
  String? get uploadError => _uploadError;
  ThemeMode get themeMode => _themeMode;

  /// Returns the per-gram rate for the currently active karat.
  double get activeRate {
    final karat = _shopSettings?.defaultKarat ?? '22k';
    final match = _rateHistory
        .where((r) => r.karat == karat && r.isActive)
        .toList();
    return match.isNotEmpty ? match.first.ratePerGram : 5960.0;
  }

  /// Returns the latest diamond rate per carat, or default ₹50,000.
  double get activeDiamondRate {
    return _diamondRateHistory.isNotEmpty
        ? _diamondRateHistory.first.ratePerCarat
        : 50000.0;
  }

  // ── Theme ─────────────────────────────────────────────────────────────────

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('theme_mode', mode.name);
  }

  Future<void> _loadThemeMode(SharedPreferences prefs) async {
    final saved = prefs.getString('theme_mode');
    if (saved != null) {
      _themeMode = ThemeMode.values.firstWhere(
        (m) => m.name == saved,
        orElse: () => ThemeMode.system,
      );
    }
  }

  // ── Cache helpers ─────────────────────────────────────────────────────────

  Future<void> _readCache(SharedPreferences prefs) async {
    try {
      final shopJson = prefs.getString(_kShopSettings);
      if (shopJson != null) {
        _shopSettings = ShopSettings.fromJson(
            jsonDecode(shopJson) as Map<String, dynamic>);
      }
      final rateJson = prefs.getString(_kRateSettings);
      if (rateJson != null) {
        final list = jsonDecode(rateJson) as List<dynamic>;
        _rateHistory = list
            .map((e) => RateSetting.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      final dRateJson = prefs.getString(_kDiamondRateSettings);
      if (dRateJson != null) {
        final list = jsonDecode(dRateJson) as List<dynamic>;
        _diamondRateHistory = list
            .map((e) => DiamondRateSetting.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {}
  }

  Future<void> _writeCache(SharedPreferences prefs) async {
    try {
      if (_shopSettings != null) {
        await prefs.setString(
            _kShopSettings, jsonEncode(_shopSettings!.toJson()));
      }
      await prefs.setString(
          _kRateSettings, jsonEncode(_rateHistory.map((r) => r.toJson()).toList()));
      await prefs.setString(
          _kDiamondRateSettings, jsonEncode(_diamondRateHistory.map((r) => r.toJson()).toList()));
    } catch (_) {}
  }

  // ── Load ──────────────────────────────────────────────────────────────────

  /// Loads settings.
  /// 1. Instantly reads cached data from device → notifies listeners (app shows immediately)
  /// 2. Fires network fetch in background → silently updates cache + UI when done
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();

    // Step 1: Read theme & cache — instant, no network
    await _loadThemeMode(prefs);
    await _readCache(prefs);
    _isLoading = _shopSettings == null; // only show spinner if truly no cache
    notifyListeners(); // <-- app is unblocked here with cached data

    // Step 2: Refresh from network in background
    _refreshFromNetwork(prefs);
  }

  Future<void> _refreshFromNetwork(SharedPreferences prefs) async {
    try {
      final shopSettings = await _repo.fetchShopSettings();
      final rateHistory = await _repo.fetchRateSettings();
      final diamondRateHistory = await _repo.fetchDiamondRateSettings();
      _shopSettings = shopSettings;
      _rateHistory = rateHistory;
      _diamondRateHistory = diamondRateHistory;
      _error = null;
      await _writeCache(prefs);
    } catch (e) {
      if (_shopSettings == null) {
        _error = e is String
            ? e
            : 'Could not load settings. Please check your connection.';
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ── Shop Settings ─────────────────────────────────────────────────────────

  Future<bool> saveShopSettings(ShopSettings settings) async {
    _isSaving = true;
    _saveError = null;
    notifyListeners();
    try {
      _shopSettings = await _repo.upsertShopSettings(settings);
      _isSaving = false;
      notifyListeners();
      // Update cache after successful save
      final prefs = await SharedPreferences.getInstance();
      await _writeCache(prefs);
      return true;
    } catch (e) {
      _saveError =
          e is String ? e : 'Failed to save settings. Please try again.';
      _isSaving = false;
      notifyListeners();
      return false;
    }
  }

  // ── Rate ─────────────────────────────────────────────────────────────────

  Future<bool> addRate(String karat, double rate) async {
    _isAddingRate = true;
    _saveError = null;
    notifyListeners();
    try {
      await _repo.insertRateSetting(karat, rate);
      _rateHistory = await _repo.fetchRateSettings();
      _isAddingRate = false;
      notifyListeners();
      // Update cache after successful rate add
      final prefs = await SharedPreferences.getInstance();
      await _writeCache(prefs);
      return true;
    } catch (e) {
      _saveError =
          e is String ? e : 'Failed to update rate. Please try again.';
      _isAddingRate = false;
      notifyListeners();
      return false;
    }
  }

  // ── Diamond Rate ──────────────────────────────────────────────────────────

  Future<bool> addDiamondRate(double ratePerCarat) async {
    _isAddingDiamondRate = true;
    _saveError = null;
    notifyListeners();
    try {
      await _repo.insertDiamondRateSetting(ratePerCarat);
      _diamondRateHistory = await _repo.fetchDiamondRateSettings();
      _isAddingDiamondRate = false;
      notifyListeners();
      final prefs = await SharedPreferences.getInstance();
      await _writeCache(prefs);
      return true;
    } catch (e) {
      _saveError =
          e is String ? e : 'Failed to update diamond rate. Please try again.';
      _isAddingDiamondRate = false;
      notifyListeners();
      return false;
    }
  }

  // ── Logo ─────────────────────────────────────────────────────────────────

  Future<String?> uploadLogoBytes(Uint8List bytes) async {
    _isUploadingLogo = true;
    _uploadError = null;
    notifyListeners();
    try {
      final url = await _repo.uploadLogoBytes(bytes);
      _isUploadingLogo = false;
      notifyListeners();
      return url;
    } catch (e) {
      _uploadError =
          e is String ? e : 'Logo upload failed. Please try again.';
      _isUploadingLogo = false;
      notifyListeners();
      return null;
    }
  }
}
