import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/valuation.dart';
import '../models/valuation_item.dart';
import '../repositories/valuation_repository.dart';

// Karat → fineness percent mapping
const Map<String, double> kKaratFineness = {
  '24k': 99.9,
  '22k': 91.6,
  '21k': 87.5,
  '20k': 83.3,
  '18k': 75.0,
  '14k': 58.5,
  '10k': 41.7,
};

class ValuationProvider extends ChangeNotifier {
  final ValuationRepository _repo;
  final _uuid = const Uuid();

  ValuationProvider(this._repo);

  // Current live valuation session
  String _customerName = '';
  String _customerPhone = '';
  String _goldKarat = '22k';
  double _goldRate = 5960.0;
  double _diamondRate = 50000.0;
  double _taxPercent = 3.0;
  String _notes = '';
  List<ValuationItem> _items = [];

  // Computed totals (sum across all items)
  double get grossTotal =>
      _items.fold(0.0, (sum, item) => sum + item.grossWeight);
  double get netTotal =>
      _items.fold(0.0, (sum, item) => sum + item.netWeight);
  double get totalGoldValue =>
      _items.fold(0.0, (sum, item) => sum + item.goldValue);
  double get totalDiamondValue =>
      _items.fold(0.0, (sum, item) => sum + item.diamondValue);
  double get totalAppraisedValue =>
      _items.fold(0.0, (sum, item) => sum + item.appraisedValue);
  double get taxAmount => totalAppraisedValue * (_taxPercent / 100);
  double get grandTotal => totalAppraisedValue + taxAmount;

  // Getters
  String get customerName => _customerName;
  String get customerPhone => _customerPhone;
  String get goldKarat => _goldKarat;
  double get goldRate => _goldRate;
  double get diamondRate => _diamondRate;
  double get taxPercent => _taxPercent;
  String get notes => _notes;
  List<ValuationItem> get items => List.unmodifiable(_items);

  // History — paginated
  List<Valuation> _history = [];
  List<Valuation> get history => List.unmodifiable(_history);

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _isLoadingMore = false;
  bool get isLoadingMore => _isLoadingMore;

  bool _hasMore = true;
  bool get hasMore => _hasMore;

  int _currentPage = 0;
  String? _lastSearch;

  String? _error;
  String? get error => _error;

  // ── Session Controls ──────────────────────────────────────────────────────

  void setCustomerName(String v) {
    _customerName = v;
    notifyListeners();
  }

  void setCustomerPhone(String v) {
    _customerPhone = v;
    notifyListeners();
  }

  void setGoldKarat(String v) {
    _goldKarat = v;
    // Only set the default — do NOT touch existing items' karat/fineness.
    // Each item manages its own karat via the per-item dropdown.
    notifyListeners();
  }

  void setGoldRate(double v) {
    _goldRate = v;
    _recalcAll();
    notifyListeners();
  }

  void setDiamondRate(double v) {
    _diamondRate = v;
    notifyListeners();
  }

  void setTaxPercent(double v) {
    _taxPercent = v;
    notifyListeners();
  }

  void setNotes(String v) {
    _notes = v;
    notifyListeners();
  }

  // ── Item Controls ─────────────────────────────────────────────────────────

  void addItem() {
    final fineness = kKaratFineness[_goldKarat] ?? 91.6;
    _items.add(ValuationItem(
      id: _uuid.v4(),
      finenessPercent: fineness,
      goldRateValuation: _goldRate,
      diamondRate: _diamondRate,
    ));
    notifyListeners();
  }

  void removeItem(String id) {
    _items.removeWhere((e) => e.id == id);
    notifyListeners();
  }

  void updateItem({
    required String id,
    String? description,
    int? totalArticles,
    double? grossWeight,
    double? stoneWeight,
    double? finenessPercent,
    double? goldRateValuation,
    double? diamondWeightCt,
    double? diamondRate,
  }) {
    final idx = _items.indexWhere((e) => e.id == id);
    if (idx == -1) return;

    final updated = _items[idx].copyWith(
      description: description,
      totalArticles: totalArticles,
      grossWeight: grossWeight,
      stoneWeight: stoneWeight,
      finenessPercent: finenessPercent,
      goldRateValuation: goldRateValuation,
      diamondWeightCt: diamondWeightCt,
      diamondRate: diamondRate,
    );
    _items[idx] = _recalcItem(updated);
    notifyListeners();
  }

  /// Core calculation for a single item:
  /// netWeight = grossWeight - stoneWeight
  /// goldRatePerKarat = goldRateValuation × (finenessPercent / 100)
  /// goldValue = netWeight × goldRatePerKarat
  /// diamondValue = diamondWeightCt × diamondRate
  /// appraisedValue = goldValue + diamondValue
  ValuationItem _recalcItem(ValuationItem item) {
    final nw = (item.grossWeight - item.stoneWeight).clamp(0.0, double.infinity);
    final rateValuation = item.goldRateValuation > 0
        ? item.goldRateValuation
        : _goldRate;
    final goldRatePerKarat = rateValuation * (item.finenessPercent / 100);
    final goldValue = nw * goldRatePerKarat;
    final diamondValue = item.diamondWeightCt * item.diamondRate;
    final appraisedValue = goldValue + diamondValue;
    return item.copyWith(
      netWeight: nw,
      goldRateValuation: rateValuation,
      goldRatePerKarat: goldRatePerKarat,
      goldValue: goldValue,
      diamondValue: diamondValue,
      appraisedValue: appraisedValue,
      totalPrice: appraisedValue,
    );
  }

  void _recalcAll() {
    for (int i = 0; i < _items.length; i++) {
      _items[i] = _recalcItem(
        _items[i].copyWith(goldRateValuation: _goldRate),
      );
    }
  }

  void resetSession() {
    _customerName = '';
    _customerPhone = '';
    _notes = '';
    _items = [];
    notifyListeners();
  }

  // ── Persistence ───────────────────────────────────────────────────────────

  Future<Valuation?> saveValuation({String? existingId}) async {
    _error = null;
    notifyListeners();
    try {
      final valuation = Valuation(
        id: existingId ?? _uuid.v4(),
        customerName: _customerName,
        customerPhone: _customerPhone,
        items: List.from(_items),
        goldRate: _goldRate,
        goldKarat: _goldKarat,
        taxPercent: _taxPercent,
        grossTotal: grossTotal,
        netTotal: netTotal,
        taxAmount: taxAmount,
        grandTotal: grandTotal,
        notes: _notes,
      );
      final saved = existingId != null
          ? await _repo.update(valuation)
          : await _repo.insert(valuation);
      return saved;
    } catch (e) {
      _error =
          e is String ? e : 'Failed to save. Please check your connection.';
      notifyListeners();
      return null;
    }
  }

  // ── History (paginated) ───────────────────────────────────────────────────

  Future<void> fetchHistory({String? search}) async {
    _isLoading = true;
    _error = null;
    _currentPage = 0;
    _lastSearch = search;
    _hasMore = true;
    notifyListeners();
    try {
      final page = await _repo.fetchPage(search: search, page: 0);
      _history = page;
      _hasMore = page.length >= ValuationRepository.pageSize;
    } catch (e) {
      _error = e is String
          ? e
          : 'Could not load history. Please check your connection.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> fetchMore() async {
    if (_isLoadingMore || !_hasMore) return;
    _isLoadingMore = true;
    notifyListeners();
    try {
      final nextPage = _currentPage + 1;
      final page =
          await _repo.fetchPage(search: _lastSearch, page: nextPage);
      if (page.isEmpty) {
        _hasMore = false;
      } else {
        _history = [..._history, ...page];
        _currentPage = nextPage;
        _hasMore = page.length >= ValuationRepository.pageSize;
      }
    } catch (_) {
      // Silent fail on load-more
    } finally {
      _isLoadingMore = false;
      notifyListeners();
    }
  }

  Future<void> deleteValuation(String id) async {
    await _repo.delete(id);
    await fetchHistory(search: _lastSearch);
  }

  void loadValuationForEdit(Valuation v) {
    _customerName = v.customerName;
    _customerPhone = v.customerPhone;
    _goldKarat = v.goldKarat;
    _goldRate = v.goldRate;
    _taxPercent = v.taxPercent;
    _notes = v.notes;
    _items = List.from(v.items);
    notifyListeners();
  }
}
