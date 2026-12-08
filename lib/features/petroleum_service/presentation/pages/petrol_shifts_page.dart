import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:sun_web_system/core/language/language_cubit/language_cubit.dart';
import 'package:sun_web_system/core/language/localized_text.dart';
import 'package:sun_web_system/core/theming/colors.dart';
import 'package:sun_web_system/features/petroleum_service/data/petrol_shifts_repository.dart';
import 'package:sun_web_system/features/spare_parts/presentation/custom_widget/app_pagination.dart';

class PetrolShiftsPage extends StatefulWidget {
  const PetrolShiftsPage({
    super.key,
    required this.branchId,
    this.repository = const PetrolShiftsRepository(),
  });

  final int branchId;
  final PetrolShiftsRepository repository;

  @override
  State<PetrolShiftsPage> createState() => _PetrolShiftsPageState();
}

class _PetrolShiftsPageState extends State<PetrolShiftsPage> {
  late Future<int> _provider;
  late Future<Map<String, dynamic>> _summary;
  late Future<List<Map<String, dynamic>>> _settlements;
  late Future<({List<Map<String, dynamic>> rows, int pageCount})> _shifts;
  int? _status = 1;
  int _page = 1;
  bool _showSettlement = false;
  bool _busy = false;

  String _t(String ar, String en) =>
      LanguageCubit.localizedValue(context, ar, en);
  PetrolShiftsRepository get _repository => widget.repository;

  @override
  void initState() {
    super.initState();
    _provider = _repository.providerId();
    _loadSummary();
    _loadShifts();
  }

  void _loadSummary() {
    _summary = _withProvider(_repository.summary);
  }

  void _loadSettlements() {
    _settlements = _withProvider(_repository.settlements);
  }

  void _loadShifts() {
    final page = _page;
    final status = _status;
    _shifts = _withProvider((id) => _repository.shifts(
          providerId: id,
          branchId: widget.branchId,
          page: page,
          status: status,
        ));
  }

  Future<T> _withProvider<T>(Future<T> Function(int) request) async {
    final id = await _provider;
    if (id <= 0) throw const PetrolShiftsException();
    return request(id);
  }

  void _refresh() {
    setState(() {
      _provider = _repository.providerId();
      _loadSummary();
      if (_showSettlement) {
        _loadSettlements();
      } else {
        _loadShifts();
      }
    });
  }

  String _money(Object? amount) {
    final value = num.tryParse('$amount');
    if (value == null) return '—';
    return '${NumberFormat.decimalPatternDigits(decimalDigits: 2).format(value)} '
        '${_t('ر.س', 'SAR')}';
  }

  String _date(Object? value) {
    if (value == null) return '—';
    final text = value.toString();
    // The module stores shift and fill dates in UTC.
    final hasZone = RegExp(r'(Z|[+-]\d\d:?\d\d)$').hasMatch(text);
    final date =
        DateTime.tryParse(hasZone || !text.contains('T') ? text : '${text}Z');
    if (date == null) return '—';
    return DateFormat('dd/MM/yyyy HH:mm').format(date.toLocal());
  }

  Widget _error(Object? error, VoidCallback retry) {
    final message = error is PetrolShiftsException ? error.message : null;
    return ListTile(
      title: LocalizedText(
          message ?? _t('تعذر تحميل البيانات', 'Unable to load data')),
      trailing: TextButton(
          onPressed: retry, child: Text(_t('إعادة المحاولة', 'Retry'))),
    );
  }

  Future<void> _decide(Map<String, dynamic> row,
      {required bool approve}) async {
    if (_busy) return;
    final shift = PetrolShiftsRepository.shiftOf(row);
    setState(() => _busy = true);
    var reason = '';
    try {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (dialog) => StatefulBuilder(
            builder: (context, updateDialog) => AlertDialog(
                  title: Text(approve
                      ? _t('اعتماد الوردية', 'Approve shift')
                      : _t('رفض الوردية', 'Reject shift')),
                  content: approve
                      ? Text(_t('اعتماد كشف هذه الوردية للتسوية؟',
                          'Approve this shift statement for settlement?'))
                      : TextFormField(
                          autofocus: true,
                          maxLength: 500,
                          onChanged: (value) {
                            updateDialog(() => reason = value.trim());
                          },
                          decoration: InputDecoration(
                              labelText: _t('سبب الرفض', 'Rejection reason')),
                        ),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(dialog),
                        child: Text(_t('رجوع', 'Back'))),
                    FilledButton(
                      onPressed: approve || reason.isNotEmpty
                          ? () => Navigator.pop(dialog, true)
                          : null,
                      child: Text(approve
                          ? _t('اعتماد', 'Approve')
                          : _t('رفض', 'Reject')),
                    ),
                  ],
                )),
      );
      if (confirm != true || !mounted) return;
      await _withProvider((id) {
        if (_number(shift['provid']) != id ||
            (widget.branchId > 0 &&
                _number(shift['branchId']) != widget.branchId)) {
          throw const PetrolShiftsException();
        }
        return _repository.decide(
          shiftId: _number(shift['id']),
          providerId: id,
          rejectionReason: approve ? null : reason,
        );
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
        approve
            ? _t('تم اعتماد الوردية', 'Shift approved')
            : _t('تم رفض الوردية', 'Shift rejected'),
      )));
      setState(() {
        _page = 1;
        _loadSummary();
        _loadShifts();
      });
    } catch (error) {
      if (!mounted) return;
      _showError(error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showError(Object error) {
    final message = error is PetrolShiftsException ? error.message : null;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: LocalizedText(
          message ?? _t('تعذر إكمال الطلب', 'Unable to complete the request')),
    ));
  }

  Future<void> _statement(Map<String, dynamic> row) async {
    if (_busy) return;
    final shiftId = _number(PetrolShiftsRepository.shiftOf(row)['id']);
    setState(() => _busy = true);
    try {
      final data = await _withProvider((id) => _repository.statement(
          shiftId: shiftId, providerId: id, branchId: widget.branchId));
      if (!mounted) return;
      final shift = PetrolShiftsRepository.shiftOf(data);
      final fills = (data['fills'] as List?)?.whereType<Map>() ?? const <Map>[];
      await showDialog<void>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: Text(_t('كشف الوردية', 'Shift statement')),
          content: SizedBox(
            width: 720,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 12,
                children: [
                  Text(
                      '${data['employeeName'] ?? row['employeeName'] ?? '—'} · ${_branch(row)}'),
                  Text(
                      '${_date(shift['startDate'])} – ${_date(shift['endDate'])}'),
                  Wrap(spacing: 24, runSpacing: 12, children: [
                    _field(
                        _t('العدادات', 'Meters'), _money(shift['meterTotal'])),
                    _field(_t('إجمالي صان', 'San total'),
                        _money(shift['sanTotal'])),
                    _field(_t('الشبكة', 'Card payments'),
                        _money(shift['cardPayments'])),
                    _field(_t('النقد المطلوب', 'Cash due'),
                        _money(shift['cashDue'])),
                    _field(_t('النقد المسلّم', 'Cash delivered'),
                        _money(shift['cashDelivered'])),
                    _field(_t('فرق النقد', 'Cash difference'),
                        _money(shift['cashDiff'])),
                  ]),
                  if (shift['notes'] case final String notes
                      when notes.trim().isNotEmpty)
                    Text('${_t('الملاحظات', 'Notes')} · $notes'),
                  if (shift['rejectReason'] case final String reason
                      when reason.trim().isNotEmpty)
                    Text('${_t('سبب الرفض', 'Rejection reason')} · $reason'),
                  const Divider(),
                  if (fills.isEmpty)
                    Text(_t('مفيش عمليات تعبئة في الوردية',
                        'No fills in this shift')),
                  for (final fill in fills)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                          '${fill['customerName'] ?? '—'} · ${_customerType(fill['userType'])}'),
                      subtitle: Text(
                        '${_date(fill['date'])} · ${fill['liters'] ?? '—'} ${_t('لتر', 'L')} '
                        '${fill['fuelName'] ?? ''} · ${_t('مضخة', 'Pump')} ${fill['pumpNo'] ?? '—'}',
                      ),
                      trailing: Text(_money(fill['amount'])),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(dialog),
                child: Text(_t('إغلاق', 'Close'))),
          ],
        ),
      );
    } catch (error) {
      if (mounted) _showError(error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _customerType(Object? value) => switch (_number(value)) {
        1 => _t('فرد', 'Individual'),
        3 => _t('سائق شركة', 'Company driver'),
        _ => '—',
      };

  String _branch(Map<String, dynamic> row) => LanguageCubit.localizedValue(
      context,
      row['branchName']?.toString(),
      row['branchLatinName']?.toString());

  static int _number(Object? value) => int.tryParse('$value') ?? 0;

  Widget _field(String label, String value) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          Text(value, style: Theme.of(context).textTheme.titleSmall),
        ],
      );

  Widget _card(Widget child) => Card(
        color: AppColors.whiteColor,
        margin: EdgeInsets.zero,
        elevation: 0,
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: AppColors.lightGreyColor),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Padding(padding: const EdgeInsets.all(16), child: child),
      );

  Widget _shiftRow(Map<String, dynamic> row) {
    final shift = PetrolShiftsRepository.shiftOf(row);
    final status = _number(shift['status']);
    final cashDiff = num.tryParse('${shift['cashDiff']}');
    final hasDifference = cashDiff != null && cashDiff.abs() >= .01;
    final statusText = switch (status) {
      0 => _t('مفتوحة', 'Open'),
      1 when hasDifference => _t('فرق نقدي', 'Cash difference'),
      1 => _t('بانتظار الاعتماد', 'Pending approval'),
      2 => _t('معتمدة', 'Approved'),
      3 => _t('مرفوضة', 'Rejected'),
      _ => '—',
    };

    return _card(Wrap(
      spacing: 20,
      runSpacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        _field(_t('العامل', 'Attendant'), '${row['employeeName'] ?? '—'}'),
        _field(
            _t('الفرع', 'Branch'), _branch(row).isEmpty ? '—' : _branch(row)),
        _field(_t('الوردية', 'Shift'),
            '${_date(shift['startDate'])} – ${_date(shift['endDate'])}'),
        _field(_t('عمليات صان', 'San fills'), '${shift['fillsCount'] ?? '—'}'),
        _field(_t('إجمالي صان', 'San total'), _money(shift['sanTotal'])),
        _field(_t('فرق النقد', 'Cash difference'), _money(shift['cashDiff'])),
        Chip(label: Text(statusText)),
        OutlinedButton(
            onPressed: _busy ? null : () => _statement(row),
            child: Text(_t('الكشف', 'Statement'))),
        if (status == 1 || status == 3)
          FilledButton(
              onPressed: _busy ? null : () => _decide(row, approve: true),
              child: Text(_t('اعتماد', 'Approve'))),
        if (status == 1)
          TextButton(
              onPressed: _busy ? null : () => _decide(row, approve: false),
              child: Text(_t('رفض', 'Reject'))),
      ],
    ));
  }

  Widget _summaryView(Map<String, dynamic> data) {
    final entries = [
      (
        _t('بانتظار الاعتماد', 'Pending approval'),
        '${data['pendingShifts'] ?? '—'}'
      ),
      (
        _t('إجمالي معتمد لم يُسوَّ', 'Approved and unsettled'),
        _money(data['approvedUnsettledAmount'])
      ),
      (_t('ضريبة القيمة المضافة', 'VAT'), _money(data['approvedUnsettledTax'])),
      (
        _t('صافي التسوية القادمة', 'Next net settlement'),
        _money(data['netToTransfer'])
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        if (widget.branchId > 0)
          Text(_t('ملخص التسوية لكل فروع المحطة',
              'Settlement summary for all station branches')),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final entry in entries)
              SizedBox(width: 200, child: _card(_field(entry.$1, entry.$2)))
          ],
        ),
      ],
    );
  }

  Widget _settlementHistory() => FutureBuilder(
        future: _settlements,
        builder: (_, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const LinearProgressIndicator();
          }
          if (snapshot.hasError) {
            return _error(snapshot.error, () => setState(_loadSettlements));
          }
          final settlements = snapshot.requireData;
          if (settlements.isEmpty) {
            return _card(
                Text(_t('لا توجد تسويات للمزوّد', 'No provider settlements')));
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              Text(_t('سجل تسويات المزوّد لكل الفروع',
                  'Provider settlement history across all branches')),
              for (final settlement in settlements)
                _card(Wrap(spacing: 24, runSpacing: 12, children: [
                  _field(_t('رقم التسوية', 'Settlement ID'),
                      '#${settlement['id'] ?? '—'}'),
                  _field(_t('التاريخ', 'Date'), _date(settlement['date'])),
                  _field(_t('الفترة', 'Period'),
                      '${_date(settlement['startDate'])} – ${_date(settlement['endDate'])}'),
                  _field(_t('الإجمالي', 'Gross amount'),
                      _money(settlement['totalAmount'])),
                  _field(_t('الضريبة', 'VAT'),
                      _money(settlement['totalTaxAmount'])),
                  _field(_t('عمولة صان', 'San commission'),
                      _money(settlement['commission'])),
                  _field(_t('الصافي', 'Net amount'),
                      _money(settlement['netAmount'])),
                  if (settlement['isTransactionSuccess']
                      case final bool success)
                    _field(
                        _t('التحويل', 'Transfer'),
                        success
                            ? _t('ناجح', 'Successful')
                            : _t('غير مؤكد', 'Unconfirmed')),
                ])),
            ],
          );
        },
      );

  @override
  Widget build(BuildContext context) {
    final tabs = <(int?, String)>[
      (1, _t('بانتظار الاعتماد', 'Pending approval')),
      (0, _t('المفتوحة', 'Open')),
      (2, _t('المعتمدة', 'Approved')),
      (3, _t('المرفوضة', 'Rejected')),
      (null, _t('الكل', 'All shifts')),
    ];
    return Scaffold(
      backgroundColor: AppColors.scaffoldColor,
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(_t('الورديات والتسوية', 'Shifts and settlement'),
                style: Theme.of(context).textTheme.titleLarge),
            trailing: IconButton(
                onPressed: _busy ? null : _refresh,
                tooltip: _t('تحديث', 'Refresh'),
                icon: const Icon(Icons.refresh)),
          ),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final tab in tabs)
              ChoiceChip(
                label: Text(tab.$2),
                selected: !_showSettlement && _status == tab.$1,
                onSelected: _busy
                    ? null
                    : (_) => setState(() {
                          _showSettlement = false;
                          _status = tab.$1;
                          _page = 1;
                          _loadShifts();
                        }),
              ),
            ChoiceChip(
              label: Text(_t('التسويات', 'Settlements')),
              selected: _showSettlement,
              onSelected: _busy || _showSettlement
                  ? null
                  : (_) => setState(() {
                        _showSettlement = true;
                        _loadSettlements();
                      }),
            ),
          ]),
          const SizedBox(height: 16),
          FutureBuilder(
            future: _summary,
            builder: (_, snapshot) =>
                snapshot.connectionState != ConnectionState.done
                    ? const LinearProgressIndicator()
                    : snapshot.hasError
                        ? _error(snapshot.error, () => setState(_loadSummary))
                        : _summaryView(snapshot.requireData),
          ),
          if (_showSettlement) ...[
            const SizedBox(height: 16),
            _settlementHistory(),
          ] else ...[
            const SizedBox(height: 16),
            FutureBuilder(
              future: _shifts,
              builder: (_, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const LinearProgressIndicator();
                }
                if (snapshot.hasError) {
                  return _error(snapshot.error, () => setState(_loadShifts));
                }
                final result = snapshot.requireData;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 10,
                  children: [
                    if (result.rows.isEmpty)
                      _card(Text(_t('لا توجد ورديات في هذا العرض',
                          'No shifts in this view'))),
                    for (final row in result.rows) _shiftRow(row),
                    if (result.pageCount > 1)
                      AppPagination(
                        currentPage: _page,
                        totalPages: result.pageCount,
                        onPageChanged: (page) {
                          if (_busy) return;
                          setState(() {
                            _page = page;
                            _loadShifts();
                          });
                        },
                      ),
                  ],
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}
