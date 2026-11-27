import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';
import '../widgets/spark_painter.dart';
import '../services/currency_service.dart';

class ConvertScreen extends StatefulWidget {
  const ConvertScreen({super.key});

  @override
  State<ConvertScreen> createState() => _ConvertScreenState();
}

class _ConvertScreenState extends State<ConvertScreen> {
  final _service = CurrencyService.instance;
  RateSnapshot? _snapshot;
  String? _loadError;

  String amount = '1000.00';
  String sendCode = 'USD';
  String receiveCode = 'EUR';
  String lastUpdated = 'Waiting for rates';
  bool isRefreshing = false;

  Map<String, double> get _rates => _snapshot?.rates ?? {'USD': 1, 'EUR': 1};

  @override
  void initState() {
    super.initState();
    _service.addListener(_preferencesChanged);
    _loadRates();
  }

  @override
  void dispose() {
    _service.removeListener(_preferencesChanged);
    super.dispose();
  }

  void _preferencesChanged() {
    if (!mounted) return;
    setState(() {
      if (_service.isReady && _rates.containsKey(_service.baseCurrency)) {
        sendCode = _service.baseCurrency;
      }
    });
    if (_service.isReady && _service.autoRefresh && _snapshot == null) {
      _loadRates();
    }
  }

  Future<void> _loadRates({bool force = false}) async {
    try {
      final snapshot = await _service.fetchRates(force: force);
      if (!mounted) return;
      setState(() {
        _snapshot = snapshot;
        _loadError = null;
        lastUpdated = _formatTime(snapshot.updatedAt.toLocal());
        if (_service.isReady &&
            snapshot.rates.containsKey(_service.baseCurrency)) {
          sendCode = _service.baseCurrency;
        }
        if (!snapshot.rates.containsKey(receiveCode)) {
          receiveCode = snapshot.rates.keys.firstWhere(
            (code) => code != sendCode,
            orElse: () => sendCode,
          );
        }
      });
      if (force && snapshot.isCached && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Offline: showing the last cached rates.'),
          ),
        );
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _loadError = error.toString());
      if (force) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not refresh rates: $error')),
        );
      }
    }
  }

  static String _formatTime(DateTime time) {
    final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
    final minute = time.minute.toString().padLeft(2, '0');
    final second = time.second.toString().padLeft(2, '0');
    final period = time.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute:$second $period';
  }

  double get _exchangeRate =>
      (_rates[receiveCode] ?? 1) / (_rates[sendCode] ?? 1);

  String get _receiveAmount {
    final value = double.tryParse(amount.replaceAll(',', '')) ?? 0;
    return (value * _exchangeRate).toStringAsFixed(_service.decimalPrecision);
  }

  void _pressKey(String value) {
    if (_service.haptics) HapticFeedback.selectionClick();
    setState(() {
      final plainAmount = amount.replaceAll(',', '');
      if (value == '⌫') {
        if (amount.isNotEmpty) amount = amount.substring(0, amount.length - 1);
        return;
      }
      if (value == 'Clear') {
        amount = '';
        return;
      }
      if (value == 'Max') {
        amount = '12450.00';
        return;
      }
      if (value.startsWith('+\$')) {
        final addition = double.tryParse(value.substring(2)) ?? 0;
        final current = double.tryParse(plainAmount) ?? 0;
        amount = (current + addition).toStringAsFixed(2);
        return;
      }

      // Keep input short, allow one decimal point, and replace a leading zero.
      if (value == '.') {
        if (plainAmount.contains('.') || plainAmount.length >= 12) return;
        amount = plainAmount.isEmpty ? '0.' : '$plainAmount.';
      } else {
        if (plainAmount.length >= 12) return;
        if (plainAmount == '0') {
          amount = value;
        } else {
          amount = '$plainAmount$value';
        }
      }
    });
  }

  Future<void> _refreshRates() async {
    if (isRefreshing) return;
    setState(() => isRefreshing = true);
    await _loadRates(force: true);
    if (!mounted) return;
    setState(() => isRefreshing = false);
  }

  void _selectCurrency(bool isSend, String code) {
    setState(() {
      if (isSend) {
        sendCode = code;
      } else {
        receiveCode = code;
      }
    });
  }

  void _swapCurrencies() {
    setState(() {
      final oldSendCode = sendCode;
      sendCode = receiveCode;
      receiveCode = oldSendCode;
    });
  }

  @override
  Widget build(BuildContext context) => CustomScrollView(
    slivers: [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        sliver: SliverList(
          delegate: SliverChildListDelegate([
            Row(
              children: [
                const Text(
                  'currency converter',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: ink,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE5F5EF),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.circle, size: 7, color: green),
                      SizedBox(width: 6),
                      Text(
                        _snapshot == null
                            ? 'Loading rates'
                            : (_snapshot!.isCached
                                  ? 'Offline Cached'
                                  : 'Live Rates'),
                        style: TextStyle(
                          fontSize: 10,
                          color: _snapshot?.isCached == true ? muted : green,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: isRefreshing ? null : _refreshRates,
                  tooltip: 'Refresh live rates',
                  icon: isRefreshing
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.refresh_rounded, color: muted),
                ),
                const CircleAvatar(
                  radius: 17,
                  backgroundColor: Color(0xFFDCEBE7),
                  child: Icon(Icons.person_rounded, color: green, size: 19),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                'Last updated: $lastUpdated',
                style: const TextStyle(fontSize: 10, color: muted),
              ),
            ),
            const SizedBox(height: 12),
            if (_loadError != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'Rates unavailable: $_loadError',
                  style: const TextStyle(color: muted, fontSize: 11),
                ),
              ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              decoration: BoxDecoration(
                color: const Color(0xFFEAF2F2),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.account_balance_wallet_outlined,
                    size: 18,
                    color: green,
                  ),
                  const SizedBox(width: 9),
                  const Text(
                    'Base currency',
                    style: TextStyle(color: muted, fontSize: 13),
                  ),
                  const Spacer(),
                  Text(
                    'Base: $sendCode',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: ink,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 15),
            _currencyCard(
              title: 'YOU SEND',
              code: sendCode,
              amount: amount,
              showBalance: true,
              onCurrency: (code) => _selectCurrency(true, code),
            ),
            const SizedBox(height: 10),
            Center(
              child: Container(
                padding: const EdgeInsets.fromLTRB(15, 9, 9, 9),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF3F1),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.trending_flat_rounded,
                      size: 17,
                      color: green,
                    ),
                    const SizedBox(width: 7),
                    Text(
                      '1 $sendCode = ${_exchangeRate.toStringAsFixed(4)} $receiveCode',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: ink,
                      ),
                    ),
                    const SizedBox(width: 10),
                    InkWell(
                      onTap: _swapCurrencies,
                      borderRadius: BorderRadius.circular(20),
                      child: const CircleAvatar(
                        radius: 15,
                        backgroundColor: Colors.white,
                        child: Icon(
                          Icons.swap_vert_rounded,
                          size: 18,
                          color: green,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            _currencyCard(
              title: 'THEY RECEIVE',
              code: receiveCode,
              amount: _receiveAmount,
              showBalance: false,
              onCurrency: (code) => _selectCurrency(false, code),
              instant: true,
            ),
            const SizedBox(height: 13),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: ['+\$10', '+\$50', '+\$100', '+\$500', 'Max']
                    .map(
                      (value) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ActionChip(
                          label: Text(
                            value,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: ink,
                              fontSize: 12,
                            ),
                          ),
                          onPressed: () => _pressKey(value),
                          backgroundColor: Colors.white,
                          side: BorderSide(color: Colors.grey.shade200),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
            const SizedBox(height: 14),
            _marketCard(),
            const SizedBox(height: 14),
            _keypad(),
          ]),
        ),
      ),
    ],
  );

  Widget _currencyCard({
    required String title,
    required String code,
    required String amount,
    required bool showBalance,
    required ValueChanged<String> onCurrency,
    bool instant = false,
  }) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 10,
                  letterSpacing: 1.2,
                  color: muted,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
              if (instant)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE6F5EE),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    '⚡ Instant',
                    style: TextStyle(
                      color: green,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 11),
          Row(
            children: [
              PopupMenuButton<String>(
                onSelected: onCurrency,
                itemBuilder: (context) => _rates.keys
                    .map(
                      (currency) => PopupMenuItem(
                        value: currency,
                        child: Text(
                          '${CurrencyService.currencyFlags[currency] ?? '💱'}  $currency',
                        ),
                      ),
                    )
                    .toList(),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: canvas,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Text(
                        CurrencyService.currencyFlags[code] ?? '💱',
                        style: const TextStyle(fontSize: 20),
                      ),
                      const SizedBox(width: 7),
                      Text(
                        code,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                      const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 19,
                        color: muted,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  amount,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontSize: showBalance ? 26 : 29,
                    fontWeight: FontWeight.w700,
                    color: ink,
                    letterSpacing: -.6,
                  ),
                ),
              ),
            ],
          ),
          if (showBalance) ...[
            const SizedBox(height: 13),
            const Divider(height: 1),
            const SizedBox(height: 10),
            const Row(
              children: [
                Text('Balance', style: TextStyle(color: muted, fontSize: 11)),
                Spacer(),
                Text(
                  'Avail: \$12,450.00',
                  style: TextStyle(
                    color: muted,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    ),
  );

  Widget _marketCard() => Card(
    child: Padding(
      padding: const EdgeInsets.all(15),
      child: Column(
        children: [
          Row(
            children: [
              const Text(
                'Exchange rate',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
              const Spacer(),
              Text(
                '${_exchangeRate.toStringAsFixed(4)} $receiveCode',
                style: const TextStyle(
                  color: green,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          const SizedBox(
            height: 39,
            width: double.infinity,
            child: CustomPaint(painter: SparkPainter()),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Text(
                'Mock mid-market rate',
                style: TextStyle(color: muted, fontSize: 10),
              ),
              const Spacer(),
              Text(
                'Updated $lastUpdated',
                style: const TextStyle(color: muted, fontSize: 10),
              ),
            ],
          ),
        ],
      ),
    ),
  );

  Widget _keypad() => Card(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(12, 11, 12, 12),
      child: Column(
        children: [
          Row(
            children: [
              const Text(
                'Enter amount',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
              ),
              const Spacer(),
              TextButton(
                onPressed: () => _pressKey('Clear'),
                child: const Text('Clear', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
          for (final row in [
            ['1', '2', '3'],
            ['4', '5', '6'],
            ['7', '8', '9'],
            ['.', '0', '⌫'],
          ])
            Row(
              children: row
                  .map(
                    (value) => Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(3),
                        child: SizedBox(
                          height: 37,
                          child: OutlinedButton(
                            onPressed: () => _pressKey(value),
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(color: Colors.grey.shade200),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(11),
                              ),
                              padding: EdgeInsets.zero,
                            ),
                            child: value == '⌫'
                                ? const Icon(Icons.backspace_outlined, size: 17)
                                : Text(
                                    value,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 15,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
        ],
      ),
    ),
  );
}
