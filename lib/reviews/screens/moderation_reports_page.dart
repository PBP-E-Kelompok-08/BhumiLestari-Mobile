import 'package:flutter/material.dart';
import 'package:bhumilestari_mobile/services/api_exception.dart';
import 'package:bhumilestari_mobile/user/user_session.dart';

import '../moderation.dart';
import '../widgets/review_card.dart';
import '../../navigation/app_route_names.dart';
import '../../navigation/app_user_role.dart';
import '../../widgets/app_bottom_navigation.dart';

class ModerationReportsPage extends StatefulWidget {
  const ModerationReportsPage({
    super.key,
    this.service,
    this.showNavigation = false,
    this.profileLabel = '',
  });
  final ModerationService? service;
  final bool showNavigation;
  final String profileLabel;
  @override
  State<ModerationReportsPage> createState() => _ModerationReportsPageState();
}

class _ModerationReportsPageState extends State<ModerationReportsPage> {
  late final ModerationService _service;
  ModerationPageData? _data;
  String _status = 'menunggu';
  int _page = 1;
  bool _loading = true, _busy = false;
  String? _error, _actionError;
  @override
  void initState() {
    super.initState();
    _service = widget.service ?? ModerationService(UserSession.apiClient);
    _load();
  }

  Future<void> _load({int page = 1}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _service.list(status: _status, page: page);
      if (!mounted) return;
      setState(() {
        _data = data;
        _page = page;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(
        () => _error =
            error is ApiException &&
                (error.statusCode == 401 || error.statusCode == 403)
            ? 'Halaman ini hanya untuk admin. Silakan login dengan akun admin.'
            : apiErrorMessage(error),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _act(ModerationReport report, ModerationAction action) async {
    if (_busy || !report.pending) return;
    setState(() => _busy = true);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: ReviewColors.surface,
        title: Text('${action.label}?'),
        content: Text(action.explanation),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: const Key('confirm-moderation'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Konfirmasi'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    try {
      if (confirmed != true) return;
      setState(() => _actionError = null);
      await _service.act(report.id, action);
      if (!mounted) return;
      await _load(); // Reset page after removing an item from the filtered queue.
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(action.explanation)));
      }
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _actionError = apiErrorMessage(error));
      if (error is ApiException &&
          (error.statusCode == 409 || error.statusCode == 404)) {
        await _load(); // Another admin may already have processed this report.
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: Theme.of(context).copyWith(
      textTheme: Theme.of(context).textTheme.apply(fontFamily: 'ReviewLatin'),
    ),
    child: Scaffold(
      backgroundColor: ReviewColors.canvas,
      bottomNavigationBar: widget.showNavigation
          ? AbsorbPointer(
              absorbing: _busy,
              child: AppBottomNavigationBar(
                role: AppUserRole.admin,
                currentRoute: AppRouteNames.reviewModeration,
                profileLabel: widget.profileLabel,
                onReselect: _loading ? null : () => _load(),
              ),
            )
          : null,
      appBar: AppBar(
        backgroundColor: ReviewColors.surface,
        foregroundColor: ReviewColors.green,
        titleSpacing: 8,
        title: const Text(
          'Moderasi Ulasan',
          style: TextStyle(
            fontFamily: 'ReviewPrompt',
            fontSize: 18,
            height: 1,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_error!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _busy ? null : () => _load(page: _page),
                      child: const Text('Coba lagi'),
                    ),
                  ],
                ),
              ),
            )
          : RefreshIndicator(
              onRefresh: () async {
                if (!_busy) await _load();
              },
              child: ListView(
                padding: const EdgeInsets.all(16),
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: _status,
                    decoration: const InputDecoration(
                      labelText: 'Status laporan',
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'menunggu',
                        child: Text('Menunggu'),
                      ),
                      DropdownMenuItem(
                        value: 'diterima',
                        child: Text('Diterima'),
                      ),
                      DropdownMenuItem(
                        value: 'ditolak',
                        child: Text('Ditolak'),
                      ),
                      DropdownMenuItem(value: 'semua', child: Text('Semua')),
                    ],
                    onChanged: _busy
                        ? null
                        : (status) {
                            _status = status!;
                            _actionError = null;
                            _load();
                          },
                  ),
                  const SizedBox(height: 16),
                  Text(
                    '${_data?.count ?? 0} laporan',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  if (_actionError != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        _actionError!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  if (_data?.reports.isEmpty ?? true)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 40),
                      child: Text(
                        'Tidak ada laporan pada status ini.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  for (final report in _data?.reports ?? <ModerationReport>[])
                    Card(
                      color: ReviewColors.surface,
                      elevation: 0,
                      child: ExpansionTile(
                        key: ValueKey('${report.id}-${report.status}'),
                        title: Text(
                          'Laporan #${report.id} · ${report.storeName}',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        subtitle: Text(
                          '${report.statusLabel} · ${report.reporter}',
                          style: const TextStyle(fontSize: 12),
                        ),
                        childrenPadding: const EdgeInsets.all(12),
                        children: [
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text('Alasan: ${report.reason}'),
                          ),
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'Tanggal: ${_date(report.createdAt)}',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                          if (report.review.hidden)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 8),
                              child: Text('Ulasan disembunyikan dari publik.'),
                            ),
                          const SizedBox(height: 12),
                          ReviewCard(review: report.review),
                          if (report.pending)
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final action in ModerationAction.values)
                                  OutlinedButton(
                                    key: Key(
                                      'moderate-${report.id}-${action.value}',
                                    ),
                                    onPressed: _busy
                                        ? null
                                        : () => _act(report, action),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: ReviewColors.green,
                                    ),
                                    child: Text(action.label),
                                  ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 16),
                  if (_page > 1 || (_data?.hasNext ?? false))
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      children: [
                        TextButton(
                          onPressed: !_busy && _page > 1
                              ? () => _load(page: _page - 1)
                              : null,
                          child: const Text('Sebelumnya'),
                        ),
                        Text('Halaman $_page'),
                        TextButton(
                          onPressed: !_busy && (_data?.hasNext ?? false)
                              ? () => _load(page: _page + 1)
                              : null,
                          child: const Text('Berikutnya'),
                        ),
                      ],
                    ),
                ],
              ),
            ),
    ),
  );
  String _date(DateTime value) {
    final date = value.toLocal();
    return '${date.day}/${date.month}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }
}
