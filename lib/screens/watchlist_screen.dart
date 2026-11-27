import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../widgets/spark_painter.dart';
import '../services/currency_service.dart';

class _Currency {
  const _Currency({
    required this.flag,
    required this.code,
    required this.name,
    required this.rate,
    required this.change,
    required this.isPositive,
    required this.region,
    this.isMajor = false,
  });

  final String flag;
  final String code;
  final String name;
  final String rate;
  final String change;
  final bool isPositive;
  final String region;
  final bool isMajor;
}

class WatchlistScreen extends StatefulWidget {
  const WatchlistScreen({super.key});

  @override
  State<WatchlistScreen> createState() => _WatchlistScreenState();
}

class _WatchlistScreenState extends State<WatchlistScreen> {
  String filter = 'All';
  String searchQuery = '';
  final _service = CurrencyService.instance;
  RateSnapshot? snapshot;
  String? loadError;
  Set<String> get favorites => _service.favorites;

  @override
  void initState() {
    super.initState();
    _service.addListener(_serviceChanged);
    _load();
  }

  @override
  void dispose() {
    _service.removeListener(_serviceChanged);
    super.dispose();
  }

  void _serviceChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _load() async {
    try {
      final result = await _service.fetchRates();
      if (mounted) {
        setState(() {
          snapshot = result;
          loadError = null;
        });
      }
    } catch (error) {
      if (mounted) setState(() => loadError = error.toString());
    }
  }

  List<_Currency> get currencies {
    final rates = snapshot?.rates;
    if (rates == null) return [];
    return rates.entries.map((entry) {
      final code = entry.key;
      return _Currency(
        flag: CurrencyService.currencyFlags[code] ?? '💱',
        code: code,
        name: CurrencyService.currencyNames[code] ?? code,
        rate: entry.value.toStringAsFixed(_service.decimalPrecision),
        change: '—',
        isPositive: true,
        region: CurrencyService.regionFor(code),
        isMajor: CurrencyService.majorCurrencies.contains(code),
      );
    }).toList()..sort((a, b) => a.code.compareTo(b.code));
  }

  List<_Currency> get filteredCurrencies {
    final query = searchQuery.trim().toLowerCase();
    return currencies.where((currency) {
      final matchesSearch =
          query.isEmpty ||
          currency.code.toLowerCase().contains(query) ||
          currency.name.toLowerCase().contains(query);
      final matchesFilter = switch (filter) {
        'Favorites' => favorites.contains(currency.code),
        'Majors' => currency.isMajor,
        'Europe' => currency.region == 'Europe',
        'Asia-Pacific' => currency.region == 'Asia-Pacific',
        _ => true,
      };
      return matchesSearch && matchesFilter;
    }).toList();
  }

  @override
  Widget build(BuildContext context) => CustomScrollView(
    slivers: [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        sliver: SliverList(
          delegate: SliverChildListDelegate([
            const Text(
              'Markets',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: ink,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              snapshot == null
                  ? (loadError == null
                        ? 'Loading exchange rates…'
                        : 'Cached rates unavailable')
                  : '${snapshot!.isCached ? 'Offline cached' : 'Live rates'} · Base ${snapshot!.base}',
              style: const TextStyle(fontSize: 11, color: muted),
            ),
            const SizedBox(height: 15),
            TextField(
              onChanged: (value) => setState(() => searchQuery = value),
              decoration: InputDecoration(
                hintText: 'Search by currency name or code...',
                hintStyle: const TextStyle(fontSize: 12, color: muted),
                prefixIcon: const Icon(Icons.search_rounded, color: muted),
                suffixIcon: searchQuery.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        onPressed: () => setState(() => searchQuery = ''),
                        icon: const Icon(Icons.close_rounded, color: muted),
                      ),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 13),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 13),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children:
                    ['All', 'Favorites', 'Majors', 'Europe', 'Asia-Pacific']
                        .map(
                          (value) => Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(
                                value == 'Favorites'
                                    ? 'Favorites (${favorites.length})'
                                    : value,
                              ),
                              selected: filter == value,
                              onSelected: (_) => setState(() => filter = value),
                              showCheckmark: false,
                              selectedColor: const Color(0xFFDDF1E9),
                              backgroundColor: Colors.white,
                              labelStyle: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: filter == value ? green : muted,
                              ),
                              side: BorderSide(
                                color: filter == value
                                    ? const Color(0xFFDDF1E9)
                                    : Colors.grey.shade200,
                              ),
                            ),
                          ),
                        )
                        .toList(),
              ),
            ),
            const SizedBox(height: 21),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Favorite pairs vs ${_service.baseCurrency}',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: ink,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAF2F2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${favorites.length}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (snapshot == null && loadError != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 30),
                child: Text(
                  'Could not load market rates: $loadError',
                  style: const TextStyle(color: muted),
                ),
              )
            else if (filteredCurrencies.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 36),
                child: Column(
                  children: [
                    const Icon(
                      Icons.search_off_rounded,
                      size: 34,
                      color: muted,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      filter == 'Favorites' && favorites.isEmpty
                          ? 'No favorite currencies yet. Tap a star to add one.'
                          : 'No currencies match your search.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: muted, fontSize: 13),
                    ),
                  ],
                ),
              )
            else
              ...filteredCurrencies.map(_currencyRow),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: const Color(0xFFEAF3F1),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline_rounded, color: green, size: 19),
                  SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      'Rates use the selected base currency. Daily percentage change is unavailable from the latest-rates endpoint.',
                      style: TextStyle(
                        color: ink,
                        fontSize: 11,
                        height: 1.4,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ]),
        ),
      ),
    ],
  );

  Widget _currencyRow(_Currency currency) {
    final isFavorite = favorites.contains(currency.code);
    return Card(
      margin: const EdgeInsets.only(bottom: 9),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
        child: Row(
          children: [
            Text(currency.flag, style: const TextStyle(fontSize: 26)),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    currency.code,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    currency.name,
                    style: const TextStyle(color: muted, fontSize: 10),
                  ),
                ],
              ),
            ),
            SizedBox(
              width: 58,
              height: 28,
              child: CustomPaint(
                painter: SparkPainter(positive: currency.isPositive),
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  currency.rate,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  currency.change,
                  style: TextStyle(
                    color: currency.isPositive
                        ? green
                        : const Color(0xFFD65C5C),
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            IconButton(
              tooltip: isFavorite
                  ? 'Remove from favorites'
                  : 'Add to favorites',
              visualDensity: VisualDensity.compact,
              onPressed: () => _service.toggleFavorite(currency.code),
              icon: Icon(
                isFavorite ? Icons.star_rounded : Icons.star_outline_rounded,
                color: isFavorite ? const Color(0xFFE9AD41) : muted,
                size: 20,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
