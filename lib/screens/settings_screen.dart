import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';
import '../widgets/app_header.dart';
import '../services/currency_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool offline = true, refresh = true, haptics = true;
  String base = 'USD', expiry = 'Every 6 hours', precision = '4 (0.0000)';
  final _service = CurrencyService.instance;
  String lastSynced = 'Not synced yet', cacheSize = '0 KB', cachedPairs = '0';
  bool syncing = false;

  @override
  void initState() {
    super.initState();
    _service.addListener(_serviceChanged);
    _loadSettings();
  }

  @override
  void dispose() {
    _service.removeListener(_serviceChanged);
    super.dispose();
  }

  void _serviceChanged() {
    if (!mounted || !_service.isReady) return;
    setState(() {
      offline = _service.offlineMode;
      refresh = _service.autoRefresh;
      haptics = _service.haptics;
      base = _service.baseCurrency;
      final digits = _service.decimalPrecision;
      precision =
          '$digits (${(1 / List<double>.filled(digits, 10).fold(1.0, (a, b) => a * b)).toStringAsFixed(digits)})';
    });
  }

  Future<void> _loadSettings() async {
    await _service.initialize();
    final cached = await _service.cachedRates();
    if (cached != null && mounted) {
      setState(() {
        lastSynced = '${cached.updatedAt.toLocal()} (cached)';
        cachedPairs = '${cached.rates.length}';
      });
    }
    await _updateCacheStats();
    _serviceChanged();
  }

  Future<void> _updateCacheStats() async {
    final bytes = await _service.cacheFootprintBytes();
    final count = await _service.cachedCurrencyCount();
    if (mounted) {
      setState(() {
        cacheSize = '${(bytes / 1024).toStringAsFixed(1)} KB';
        cachedPairs = '$count';
      });
    }
  }

  Future<void> _copyApiUrl() async {
    await Clipboard.setData(
      const ClipboardData(text: 'https://api.frankfurter.dev/v1/latest'),
    );
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('API URL copied.')));
    }
  }

  Future<void> _syncRates() async {
    if (syncing) return;
    setState(() => syncing = true);
    try {
      final result = await _service.fetchRates(base: base, force: true);
      if (!mounted) return;
      setState(() {
        lastSynced =
            '${result.updatedAt.toLocal()}${result.isCached ? ' (cached)' : ''}';
        cachedPairs = '${result.rates.length}';
      });
      await _updateCacheStats();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result.isCached
                  ? 'Offline: loaded cached rates.'
                  : 'Rates synced successfully.',
            ),
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Sync failed: $error')));
      }
    } finally {
      if (mounted) setState(() => syncing = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
    children: [
      const AppHeader(),
      const SizedBox(height: 18),
      const Text(
        'Settings & Offline',
        style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: ink),
      ),
      const SizedBox(height: 4),
      const Text(
        'Manage Frankfurter API sync, local rate cache, and app preferences',
        style: TextStyle(fontSize: 14, height: 1.45, color: Color(0xFF454A5C)),
      ),
      const SizedBox(height: 16),
      _sectionHeader('DATA & API SOURCE', '● ECB / Frankfurter v1'),
      _panel([
        _apiTile(),
        _divider(),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'api.frankfurter.dev/v1/latest',
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF42485C),
                    fontFamily: 'monospace',
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: _copyApiUrl,
                icon: const Icon(Icons.copy_rounded, size: 14),
                label: const Text('Copy', style: TextStyle(fontSize: 11)),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                ),
              ),
            ],
          ),
        ),
        _divider(),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 15),
          child: Column(
            children: [
              SizedBox(
                width: double.infinity,
                height: 44,
                child: FilledButton.icon(
                  onPressed: syncing ? null : _syncRates,
                  icon: syncing
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.sync_rounded, size: 16),
                  label: const Text(
                    'Force API Sync Now',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: blue,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(9),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '◷  Last Synced: $lastSynced',
                style: const TextStyle(fontSize: 12, color: Color(0xFF454A5C)),
              ),
            ],
          ),
        ),
      ]),
      const SizedBox(height: 16),
      _sectionHeader('OFFLINE & LOCAL CACHE', 'SharedPreferences'),
      _panel([
        _switchTile(
          Icons.cloud_off_outlined,
          'Offline Mode',
          'Serve cached exchange rates when offline',
          offline,
          (v) => _service.setOfflineMode(v),
        ),
        _divider(),
        _choiceTile(
          Icons.av_timer_rounded,
          'Cache Expiry\nInterval',
          'Background invalidation\nfrequency',
          expiry,
          ['Every hour', 'Every 6 hours', 'Every 12 hours', 'Every day'],
          (v) => setState(() => expiry = v),
        ),
        _divider(),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 15, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.storage_rounded,
                    size: 17,
                    color: Color(0xFF42485C),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Local Rate Cache',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: ink,
                    ),
                  ),
                  const Spacer(),
                  _badge(offline ? 'Offline' : 'Ready', green),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: _stat('Storage Footprint', cacheSize)),
                  const SizedBox(width: 8),
                  Expanded(child: _stat('Cached Pairs', '$cachedPairs Pairs')),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 40,
                child: OutlinedButton.icon(
                  onPressed: () => _confirmClear(context),
                  icon: const Icon(Icons.delete_outline_rounded, size: 16),
                  label: const Text(
                    'Clear Cache & Reset',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFD00019),
                    side: const BorderSide(color: Color(0xFFFFC7CB)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(9),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ]),
      const SizedBox(height: 16),
      _sectionHeader('PREFERENCES', ''),
      _panel([
        _choiceTile(
          Icons.monetization_on_outlined,
          'Base Currency',
          'Default calculation standard',
          base,
          CurrencyService.currencyNames.keys.toList()..sort(),
          (v) => _service.setBaseCurrency(v),
          compact: true,
        ),
        _divider(),
        _choiceTile(
          Icons.pin_outlined,
          'Decimal Precision',
          'Rounding threshold for rates',
          precision,
          ['2 (0.00)', '3 (0.000)', '4 (0.0000)', '6 (0.000000)'],
          (v) => _service.setDecimalPrecision(int.parse(v.split(' ').first)),
          compact: true,
        ),
        _divider(),
        _switchTile(
          Icons.bolt_rounded,
          'Auto-Refresh on Launch',
          'Fetch fresh rates upon opening',
          refresh,
          (v) => _service.setAutoRefresh(v),
        ),
        _divider(),
        _switchTile(
          Icons.vibration_rounded,
          'Haptic Feedback',
          'Tactile feedback on keypad input',
          haptics,
          (v) => _service.setHaptics(v),
        ),
      ]),
    ],
  );

  Widget _sectionHeader(String title, String trailing) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 0, 4, 6),
    child: Row(
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Color(0xFF70788C),
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: .7,
          ),
        ),
        const Spacer(),
        if (trailing.isNotEmpty)
          Text(
            trailing,
            style: TextStyle(
              color: trailing.startsWith('●') ? green : const Color(0xFF41465A),
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
      ],
    ),
  );
  Widget _panel(List<Widget> children) => Container(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(13),
      border: Border.all(color: const Color(0xFFE5ECFF)),
      boxShadow: const [
        BoxShadow(
          color: Color(0x08001B55),
          blurRadius: 4,
          offset: Offset(0, 2),
        ),
      ],
    ),
    child: Column(children: children),
  );
  Widget _divider() => const Padding(
    padding: EdgeInsets.symmetric(horizontal: 16),
    child: Divider(height: 1, color: Color(0xFFE1E9FF)),
  );
  Widget _iconBox(IconData icon) => Container(
    width: 36,
    height: 36,
    decoration: BoxDecoration(
      color: const Color(0xFFEFF3FF),
      borderRadius: BorderRadius.circular(9),
    ),
    child: Icon(icon, size: 20, color: blue),
  );
  Widget _apiTile() => Padding(
    padding: const EdgeInsets.all(16),
    child: Row(
      children: [
        _iconBox(Icons.hub_outlined),
        const SizedBox(width: 12),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Frankfurter Rates API',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: ink,
                ),
              ),
              SizedBox(height: 3),
              Text(
                'European Central Bank Reference',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: Color(0xFF42485C)),
              ),
            ],
          ),
        ),
        _badge('● Connected', const Color(0xFF00A77D)),
      ],
    ),
  );
  Widget _badge(String text, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
    decoration: BoxDecoration(
      color: const Color(0xFFE0FBF1),
      borderRadius: BorderRadius.circular(15),
    ),
    child: Text(
      text,
      style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w700),
    ),
  );
  Widget _switchTile(
    IconData icon,
    String title,
    String subtitle,
    bool value,
    ValueChanged<bool> onChanged,
  ) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
    child: Row(
      children: [
        _iconBox(icon),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: ink,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 12,
                  height: 1.25,
                  color: Color(0xFF42485C),
                ),
              ),
            ],
          ),
        ),
        Switch(
          value: value,
          onChanged: onChanged,
          activeThumbColor: Colors.white,
          activeTrackColor: blue,
        ),
      ],
    ),
  );
  Widget _choiceTile(
    IconData icon,
    String title,
    String subtitle,
    String value,
    List<String> options,
    ValueChanged<String> onChanged, {
    bool compact = false,
  }) => Padding(
    padding: EdgeInsets.symmetric(horizontal: 16, vertical: compact ? 11 : 13),
    child: Row(
      children: [
        _iconBox(icon),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: ink,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 12,
                  height: 1.25,
                  color: Color(0xFF42485C),
                ),
              ),
            ],
          ),
        ),
        PopupMenuButton<String>(
          initialValue: value,
          onSelected: onChanged,
          itemBuilder: (_) => options
              .map((v) => PopupMenuItem(value: v, child: Text(v)))
              .toList(),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (compact && title == 'Base Currency')
                Container(
                  width: 21,
                  height: 21,
                  margin: const EdgeInsets.only(right: 6),
                  decoration: const BoxDecoration(
                    color: Color(0xFFDDE5FF),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      value == 'USD' ? '\$' : value[0],
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                        color: ink,
                      ),
                    ),
                  ),
                ),
              Text(
                value,
                style: TextStyle(
                  fontSize: compact ? 12 : 13,
                  fontWeight: FontWeight.w700,
                  color: compact ? ink : blue,
                  fontFamily: title == 'Decimal Precision' ? 'monospace' : null,
                ),
              ),
              Icon(
                compact
                    ? Icons.keyboard_arrow_down_rounded
                    : Icons.chevron_right_rounded,
                size: 20,
                color: muted,
              ),
            ],
          ),
        ),
      ],
    ),
  );
  Widget _stat(String label, String value) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      border: Border.all(color: const Color(0xFFE5ECFF)),
      borderRadius: BorderRadius.circular(9),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 10, color: muted)),
        const SizedBox(height: 3),
        Text(
          value,
          style: const TextStyle(
            fontFamily: 'monospace',
            fontWeight: FontWeight.w700,
            fontSize: 15,
            color: ink,
          ),
        ),
      ],
    ),
  );
  void _confirmClear(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear local cache?'),
        content: const Text(
          'Cached exchange rates and trend history will be removed. Your preferences and favorites will remain saved.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await _service.clearCache();
              if (!mounted) return;
              setState(() {
                cacheSize = '0 KB';
                cachedPairs = '0';
                lastSynced = 'Cache cleared';
              });
              ScaffoldMessenger.of(this.context).showSnackBar(
                const SnackBar(
                  content: Text('Cached rates and trend history cleared.'),
                ),
              );
            },
            child: const Text('Clear', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
