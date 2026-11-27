import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Owns API access, local cache, and the small set of app-wide preferences.
/// Screens use this singleton so changing a setting updates other open tabs.
class CurrencyService extends ChangeNotifier {
  CurrencyService._();
  static final CurrencyService instance = CurrencyService._();

  static const _apiRoot = 'https://api.frankfurter.dev/v1';
  static const _ratesPrefix = 'cache_rates_';
  static const _historyPrefix = 'cache_history_';
  static const Map<String, String> currencyNames = {
    'USD': 'US Dollar',
    'EUR': 'Euro',
    'GBP': 'British Pound',
    'JPY': 'Japanese Yen',
    'CHF': 'Swiss Franc',
    'CAD': 'Canadian Dollar',
    'AUD': 'Australian Dollar',
    'NZD': 'New Zealand Dollar',
    'CNY': 'Chinese Yuan',
    'INR': 'Indian Rupee',
    'PKR': 'Pakistani Rupee',
    'SGD': 'Singapore Dollar',
    'MXN': 'Mexican Peso',
    'BRL': 'Brazilian Real',
    'ZAR': 'South African Rand',
    'TRY': 'Turkish Lira',
    'NOK': 'Norwegian Krone',
    'SEK': 'Swedish Krona',
    'DKK': 'Danish Krone',
    'PLN': 'Polish Zloty',
    'CZK': 'Czech Koruna',
    'HUF': 'Hungarian Forint',
  };
  static const Map<String, String> currencyFlags = {
    'USD': '🇺🇸',
    'EUR': '🇪🇺',
    'GBP': '🇬🇧',
    'JPY': '🇯🇵',
    'CHF': '🇨🇭',
    'CAD': '🇨🇦',
    'AUD': '🇦🇺',
    'NZD': '🇳🇿',
    'CNY': '🇨🇳',
    'INR': '🇮🇳',
    'PKR': '🇵🇰',
    'SGD': '🇸🇬',
    'MXN': '🇲🇽',
    'BRL': '🇧🇷',
    'ZAR': '🇿🇦',
    'TRY': '🇹🇷',
    'NOK': '🇳🇴',
    'SEK': '🇸🇪',
    'DKK': '🇩🇰',
    'PLN': '🇵🇱',
    'CZK': '🇨🇿',
    'HUF': '🇭🇺',
    'BGN': '🇧🇬',
    'HKD': '🇭🇰',
    'IDR': '🇮🇩',
    'ILS': '🇮🇱',
    'ISK': '🇮🇸',
    'KRW': '🇰🇷',
    'MYR': '🇲🇾',
    'PHP': '🇵🇭',
    'RON': '🇷🇴',
    'THB': '🇹🇭',
    'RUB': '🇷🇺',
    'UAH': '🇺🇦',
    'AED': '🇦🇪',
    'BHD': '🇧🇭',
    'CLP': '🇨🇱',
    'COP': '🇨🇴',
    'EGP': '🇪🇬',
    'JOD': '🇯🇴',
    'MAD': '🇲🇦',
    'QAR': '🇶🇦',
    'SAR': '🇸🇦',
    'TWD': '🇹🇼',
    'VND': '🇻🇳',
  };
  static const Set<String> majorCurrencies = {
    'EUR',
    'GBP',
    'CHF',
    'JPY',
    'AUD',
    'CAD',
  };
  static String regionFor(String code) {
    if (const {
      'EUR',
      'GBP',
      'CHF',
      'NOK',
      'SEK',
      'DKK',
      'PLN',
      'CZK',
      'HUF',
      'TRY',
    }.contains(code)) {
      return 'Europe';
    }
    if (const {
      'JPY',
      'CNY',
      'INR',
      'PKR',
      'AUD',
      'NZD',
      'SGD',
    }.contains(code)) {
      return 'Asia-Pacific';
    }
    return 'Americas';
  }

  SharedPreferences? _prefs;
  bool _ready = false;
  bool _offlineMode = false;
  bool _autoRefresh = true;
  bool _haptics = true;
  String _baseCurrency = 'USD';
  int _decimalPrecision = 4;
  Set<String> _favorites = {'EUR', 'JPY'};

  bool get isReady => _ready;
  bool get offlineMode => _offlineMode;
  bool get autoRefresh => _autoRefresh;
  bool get haptics => _haptics;
  String get baseCurrency => _baseCurrency;
  int get decimalPrecision => _decimalPrecision;
  Set<String> get favorites => Set.unmodifiable(_favorites);

  Future<void> initialize() async {
    if (_ready) return;
    _prefs = await SharedPreferences.getInstance();
    final p = _prefs!;
    _baseCurrency = p.getString('baseCurrency') ?? 'USD';
    _offlineMode = p.getBool('offlineMode') ?? false;
    _decimalPrecision = p.getInt('decimalPrecision') ?? 4;
    _autoRefresh = p.getBool('autoRefresh') ?? true;
    _haptics = p.getBool('haptics') ?? true;
    _favorites = (p.getStringList('favorites') ?? ['EUR', 'JPY']).toSet();
    _ready = true;
    notifyListeners();
  }

  Future<void> _ensureReady() async {
    if (!_ready) await initialize();
  }

  Future<void> setBaseCurrency(String value) async {
    await _ensureReady();
    _baseCurrency = value;
    await _prefs!.setString('baseCurrency', value);
    notifyListeners();
  }

  Future<void> setOfflineMode(bool value) async {
    await _ensureReady();
    _offlineMode = value;
    await _prefs!.setBool('offlineMode', value);
    notifyListeners();
  }

  Future<void> setDecimalPrecision(int value) async {
    await _ensureReady();
    _decimalPrecision = value;
    await _prefs!.setInt('decimalPrecision', value);
    notifyListeners();
  }

  Future<void> setAutoRefresh(bool value) async {
    await _ensureReady();
    _autoRefresh = value;
    await _prefs!.setBool('autoRefresh', value);
    notifyListeners();
  }

  Future<void> setHaptics(bool value) async {
    await _ensureReady();
    _haptics = value;
    await _prefs!.setBool('haptics', value);
    notifyListeners();
  }

  Future<void> toggleFavorite(String code) async {
    await _ensureReady();
    if (!_favorites.add(code)) _favorites.remove(code);
    await _prefs!.setStringList('favorites', _favorites.toList()..sort());
    notifyListeners();
  }

  Future<void> setFavorite(String code, bool favorite) async {
    await _ensureReady();
    if (favorite) {
      _favorites.add(code);
    } else {
      _favorites.remove(code);
    }
    await _prefs!.setStringList('favorites', _favorites.toList()..sort());
    notifyListeners();
  }

  /// Returns units of each currency per one [base]. A cached snapshot is used
  /// whenever offline mode is enabled or the HTTP request fails.
  Future<RateSnapshot> fetchRates({String? base, bool force = false}) async {
    await _ensureReady();
    final selectedBase = base ?? _baseCurrency;
    final cacheKey = '$_ratesPrefix$selectedBase';
    final cached = _readRates(cacheKey, selectedBase);
    if (_offlineMode && cached != null) return cached.copy(isCached: true);
    if (_offlineMode && cached == null) {
      throw const CurrencyServiceException(
        'No cached rates are available offline.',
      );
    }
    if (!force && !_autoRefresh && cached != null) return cached;

    try {
      final uri = Uri.parse('$_apiRoot/latest')
          .replace(queryParameters: {'base': selectedBase});
      final response = await http.get(uri).timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) {
        throw CurrencyServiceException(
          'Rate service returned HTTP ${response.statusCode}.',
        );
      }
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final rates = <String, double>{selectedBase: 1};
      (body['rates'] as Map<String, dynamic>).forEach((code, value) {
        rates[code] = (value as num).toDouble();
      });
      // Store the precise fetch time; the API's separate date field is only a day.
      final date = DateTime.now().toUtc();
      final snapshot = RateSnapshot(
        base: selectedBase,
        rates: rates,
        updatedAt: date,
        isCached: false,
      );
      await _writeRates(cacheKey, snapshot);
      return snapshot;
    } catch (error) {
      if (cached != null) return cached.copy(isCached: true);
      if (error is CurrencyServiceException) rethrow;
      throw CurrencyServiceException('Could not load rates: $error');
    }
  }

  RateSnapshot? _readRates(String key, String base) {
    final raw = _prefs!.getString(key);
    if (raw == null) return null;
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      final rates = (json['rates'] as Map<String, dynamic>).map(
        (code, value) => MapEntry(code, (value as num).toDouble()),
      );
      return RateSnapshot(
        base: base,
        rates: rates,
        updatedAt: DateTime.parse(json['updatedAt'] as String),
        isCached: true,
      );
    } catch (_) {
      return null;
    }
  }

  /// Reads the saved snapshot without making a network request.
  Future<RateSnapshot?> cachedRates({String? base}) async {
    await _ensureReady();
    final selectedBase = base ?? _baseCurrency;
    return _readRates('$_ratesPrefix$selectedBase', selectedBase);
  }

  Future<void> _writeRates(String key, RateSnapshot snapshot) async {
    final json = jsonEncode({
      'rates': snapshot.rates,
      'updatedAt': snapshot.updatedAt.toIso8601String(),
    });
    await _prefs!.setString(key, json);
    // Keep a separately addressable currency list for the watchlist.
    await _prefs!.setStringList(
      'cache_currencies_${snapshot.base}',
      snapshot.rates.keys.toList()..sort(),
    );
  }

  /// Loads historical USD/EUR points. Frankfurter returns business days, so a
  /// one-day chart requests a few calendar days to include the last close.
  Future<HistorySnapshot> fetchHistory({
    required int days,
    bool force = false,
  }) async {
    await _ensureReady();
    final end = DateTime.now().toUtc();
    final start = end.subtract(Duration(days: days == 1 ? 4 : days));
    String dateText(DateTime d) =>
        '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    final startText = dateText(start), endText = dateText(end);
    final key = '$_historyPrefix${days}_USD_EUR';
    final cached = _readHistory(key);
    if (_offlineMode && cached != null) return cached.copy(isCached: true);
    if (_offlineMode && cached == null) {
      throw const CurrencyServiceException(
        'No cached trend data is available offline.',
      );
    }
    if (!force && !_autoRefresh && cached != null) return cached;
    try {
      final uri = Uri.parse('$_apiRoot/$startText..$endText')
          .replace(queryParameters: {'base': 'USD', 'symbols': 'EUR'});
      final response = await http.get(uri).timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) {
        throw CurrencyServiceException(
          'Trend service returned HTTP ${response.statusCode}.',
        );
      }
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final rawRates = body['rates'] as Map<String, dynamic>;
      final points =
          rawRates.entries
              .map(
                (entry) => HistoryPoint(
                  date: DateTime.parse(entry.key),
                  rate: ((entry.value as Map<String, dynamic>)['EUR'] as num)
                      .toDouble(),
                ),
              )
              .toList()
            ..sort((a, b) => a.date.compareTo(b.date));
      if (points.isEmpty) {
        throw const CurrencyServiceException(
          'No historical rates were returned.',
        );
      }
      final result = HistorySnapshot(points: points, isCached: false);
      await _prefs!.setString(
        key,
        jsonEncode(
          points
              .map((p) => {'date': dateText(p.date), 'rate': p.rate})
              .toList(),
        ),
      );
      return result;
    } catch (error) {
      if (cached != null) return cached.copy(isCached: true);
      if (error is CurrencyServiceException) rethrow;
      throw CurrencyServiceException('Could not load trend data: $error');
    }
  }

  HistorySnapshot? _readHistory(String key) {
    final raw = _prefs!.getString(key);
    if (raw == null) return null;
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return HistorySnapshot(
        points: list.map((item) {
          final map = item as Map<String, dynamic>;
          return HistoryPoint(
            date: DateTime.parse(map['date'] as String),
            rate: (map['rate'] as num).toDouble(),
          );
        }).toList(),
        isCached: true,
      );
    } catch (_) {
      return null;
    }
  }

  Future<int> cacheFootprintBytes() async {
    await _ensureReady();
    var bytes = 0;
    for (final key in _prefs!.getKeys()) {
      if (key.startsWith(_ratesPrefix) ||
          key.startsWith(_historyPrefix) ||
          key.startsWith('cache_currencies_')) {
        final value = _prefs!.get(key);
        bytes += utf8.encode(key).length + utf8.encode(value.toString()).length;
      }
    }
    return bytes;
  }

  Future<int> cachedCurrencyCount() async {
    await _ensureReady();
    final codes = <String>{};
    for (final key in _prefs!.getKeys().where(
      (key) => key.startsWith('cache_currencies_'),
    )) {
      codes.addAll(_prefs!.getStringList(key) ?? const []);
    }
    return codes.length;
  }

  Future<void> clearCache() async {
    await _ensureReady();
    for (final key in _prefs!.getKeys().toList()) {
      if (key.startsWith(_ratesPrefix) ||
          key.startsWith(_historyPrefix) ||
          key.startsWith('cache_currencies_')) {
        await _prefs!.remove(key);
      }
    }
  }
}

class RateSnapshot {
  const RateSnapshot({
    required this.base,
    required this.rates,
    required this.updatedAt,
    required this.isCached,
  });
  final String base;
  final Map<String, double> rates;
  final DateTime updatedAt;
  final bool isCached;
  RateSnapshot copy({bool? isCached}) => RateSnapshot(
    base: base,
    rates: rates,
    updatedAt: updatedAt,
    isCached: isCached ?? this.isCached,
  );
}

class HistoryPoint {
  const HistoryPoint({required this.date, required this.rate});
  final DateTime date;
  final double rate;
}

class HistorySnapshot {
  const HistorySnapshot({required this.points, required this.isCached});
  final List<HistoryPoint> points;
  final bool isCached;
  HistorySnapshot copy({bool? isCached}) =>
      HistorySnapshot(points: points, isCached: isCached ?? this.isCached);
}

class CurrencyServiceException implements Exception {
  const CurrencyServiceException(this.message);
  final String message;
  @override
  String toString() => message;
}
