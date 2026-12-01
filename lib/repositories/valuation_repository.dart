import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/valuation.dart';
import '../models/shop_settings.dart';

const _kTimeout = Duration(seconds: 90);
const _kMaxRetries = 3;
const _kRetryDelay = Duration(seconds: 5);

/// Converts low-level network exceptions into user-friendly messages.
String _friendlyError(Object e) {
  final msg = e.toString();
  if (e is SocketException ||
      msg.contains('SocketException') ||
      msg.contains('Connection refused') ||
      msg.contains('Connection reset') ||
      msg.contains('errno')) {
    return 'No internet connection. Please check your network and try again.';
  }
  if (msg.contains('timed out') || msg.contains('TimeoutException')) {
    return 'Request timed out. Please check your connection and try again.';
  }
  if (msg.contains('host lookup') || msg.contains('Failed host')) {
    return 'Cannot reach server. Please check your internet connection.';
  }
  if (msg.contains('401') || msg.contains('403')) {
    return 'Authentication error. Please sign out and sign in again.';
  }
  if (msg.contains('404')) {
    return 'Data not found. Please try again.';
  }
  if (msg.contains('500') || msg.contains('503')) {
    return 'Server error. Please try again in a moment.';
  }
  return 'Something went wrong. Please try again.';
}

/// Retries [fn] up to [_kMaxRetries] times on timeout/socket errors.
Future<T> _withRetry<T>(Future<T> Function() fn) async {
  int attempt = 0;
  while (true) {
    try {
      return await fn();
    } catch (e) {
      final msg = e.toString();
      final isRetryable = e is SocketException ||
          msg.contains('timed out') ||
          msg.contains('TimeoutException') ||
          msg.contains('SocketException') ||
          msg.contains('host lookup');
        if (isRetryable && attempt < _kMaxRetries) {
          attempt++;
          await Future.delayed(_kRetryDelay);
        continue;
      }
      rethrow;
    }
  }
}

class ValuationRepository {
  SupabaseClient get _client => Supabase.instance.client;

  // ── Valuations ─────────────────────────────────────────────────────────────

  static const int pageSize = 20;

  Future<List<Valuation>> fetchPage({
    String? search,
    int page = 0,
  }) async {
    try {
      var query = _client
          .from('valuations')
          .select()
          .order('created_at', ascending: false)
          .range(page * pageSize, (page + 1) * pageSize - 1);

      final data =
          await _withRetry(() => query.timeout(_kTimeout));

      final all = data.map((e) => Valuation.fromJson(e)).toList();

      if (search != null && search.trim().isNotEmpty) {
        final q = search.trim().toLowerCase();
        return all
            .where((v) =>
                v.customerName.toLowerCase().contains(q) ||
                v.customerPhone.contains(q))
            .toList();
      }
      return all;
    } catch (e) {
      throw _friendlyError(e);
    }
  }

  Future<Valuation> insert(Valuation valuation) async {
    try {
      final data = await _withRetry(() => _client
          .from('valuations')
          .insert(valuation.toJson())
          .select()
          .single()
          .timeout(_kTimeout));
      return Valuation.fromJson(data);
    } catch (e) {
      throw _friendlyError(e);
    }
  }

  Future<Valuation> update(Valuation valuation) async {
    try {
      final data = await _withRetry(() => _client
          .from('valuations')
          .update(valuation.toJson())
          .eq('id', valuation.id)
          .select()
          .single()
          .timeout(_kTimeout));
      return Valuation.fromJson(data);
    } catch (e) {
      throw _friendlyError(e);
    }
  }

  Future<void> delete(String id) async {
    try {
      await _withRetry(() => _client
          .from('valuations')
          .delete()
          .eq('id', id)
          .timeout(_kTimeout));
    } catch (e) {
      throw _friendlyError(e);
    }
  }

  // ── Shop Settings ──────────────────────────────────────────────────────────

  Future<ShopSettings?> fetchShopSettings() async {
    try {
      final data = await _withRetry(() => _client
          .from('shop_settings')
          .select()
          .limit(1)
          .timeout(_kTimeout));
      if (data.isNotEmpty) {
        return ShopSettings.fromJson(data.first);
      }
      return null;
    } catch (e) {
      throw _friendlyError(e);
    }
  }

  Future<ShopSettings> upsertShopSettings(ShopSettings settings) async {
    try {
      final payload = settings.toJson();
      final data = await _withRetry(() => _client
          .from('shop_settings')
          .upsert(payload)
          .select()
          .single()
          .timeout(_kTimeout));
      return ShopSettings.fromJson(data);
    } catch (e) {
      throw _friendlyError(e);
    }
  }

  // ── Rate Settings ──────────────────────────────────────────────────────────

  Future<List<RateSetting>> fetchRateSettings() async {
    try {
      final data = await _withRetry(() => _client
          .from('rate_settings')
          .select()
          .order('created_at', ascending: false)
          .timeout(_kTimeout));
      return data.map((e) => RateSetting.fromJson(e)).toList();
    } catch (e) {
      throw _friendlyError(e);
    }
  }

  Future<void> insertRateSetting(String karat, double rate) async {
    try {
      await _withRetry(() => _client
          .from('rate_settings')
          .update({'is_active': false})
          .eq('karat', karat)
          .timeout(_kTimeout));

      await _withRetry(() => _client.from('rate_settings').insert({
            'karat': karat,
            'rate_per_gram': rate,
            'is_active': true,
          }).timeout(_kTimeout));
    } catch (e) {
      throw _friendlyError(e);
    }
  }

  // ── Diamond Rate Settings ──────────────────────────────────────────────────

  Future<List<DiamondRateSetting>> fetchDiamondRateSettings() async {
    try {
      final data = await _withRetry(() => _client
          .from('diamond_rate_settings')
          .select()
          .order('set_at', ascending: false)
          .timeout(_kTimeout));
      return data.map((e) => DiamondRateSetting.fromJson(e)).toList();
    } catch (e) {
      throw _friendlyError(e);
    }
  }

  Future<void> insertDiamondRateSetting(double ratePerCarat) async {
    try {
      await _withRetry(() => _client.from('diamond_rate_settings').insert({
            'rate_per_carat': ratePerCarat,
          }).timeout(_kTimeout));
    } catch (e) {
      throw _friendlyError(e);
    }
  }

  // ── Storage (Logo) ─────────────────────────────────────────────────────────

  Future<String?> uploadLogoBytes(Uint8List bytes) async {
    try {
      const fileName = 'shop_logo.png';

      // Delete old file first so upsert doesn't hit RLS update check
      try {
        await _client.storage.from('shop-assets').remove([fileName]);
      } catch (_) {
        // Ignore — file may not exist yet
      }

        await _withRetry(() => _client.storage
            .from('shop-assets')
            .uploadBinary(fileName, bytes,
                fileOptions: const FileOptions(
                  contentType: 'image/png',
                  upsert: true,
                )).timeout(_kTimeout));

      // Add timestamp cache-buster so Image.network reloads the new image
      final baseUrl =
          _client.storage.from('shop-assets').getPublicUrl(fileName);
      final ts = DateTime.now().millisecondsSinceEpoch;
      return '$baseUrl?t=$ts';
    } catch (e) {
      throw _friendlyError(e);
    }
  }
}
