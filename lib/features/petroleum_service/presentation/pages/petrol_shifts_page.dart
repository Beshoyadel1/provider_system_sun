import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:sun_web_system/core/language/language_cubit/language_cubit.dart';
import 'package:sun_web_system/core/language/localized_text.dart';
import 'package:sun_web_system/core/theming/colors.dart';
import 'package:sun_web_system/core/theming/fonts.dart';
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
  late Future<PetrolSettlementSummary> _summary;
  late Future<({bool canSettle, int pendingShifts})> _eligibility;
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
    _loadEligibility();
  }

  void _loadEligibility() {
    _eligibility = _withProvider(_repository.settlementEligibility);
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
    return _card(Wrap(
      spacing: 12,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        LocalizedText(
            message ?? _t('تعذر تحميل البيانات', 'Unable to load data')),
        OutlinedButton.icon(
          onPressed: retry,
          icon: const Icon(Icons.refresh_rounded, size: 18),
          label: Text(_t('إعادة المحاولة', 'Retry')),
        ),
      ],
    ));
  }

  Future<void> _decide(BuildContext context, Map<String, dynamic> row,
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
                  title: _heading(
                    approve ? Icons.check_rounded : Icons.close_rounded,
                    approve
                        ? _t('اعتماد الوردية', 'Approve shift')
                        : _t('رفض الوردية', 'Reject shift'),
                  ),
                  content: approve
                      ? Text(_t('اعتماد كشف هذه الوردية للتسوية؟',
                          'Approve this shift statement for settlement?'))
                      : TextFormField(
                          autofocus: true,
                          maxLength: 500,
                          minLines: 2,
                          maxLines: 4,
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
                      style: approve
                          ? null
                          : FilledButton.styleFrom(
                              backgroundColor: Colors.red.shade800),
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
      if (confirm != true || !context.mounted) return;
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
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
          approve
              ? _t('تم اعتماد الوردية', 'Shift approved')
              : _t('تم رفض الوردية', 'Shift rejected'),
          style: const TextStyle(fontFamily: AppFonts.readexProFontFamily),
        ),
      ));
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
        message ?? _t('تعذر إكمال الطلب', 'Unable to complete the request'),
        style: const TextStyle(fontFamily: AppFonts.readexProFontFamily),
      ),
    ));
  }

  Future<void> _statement(
      BuildContext context, Map<String, dynamic> row) async {
    if (_busy) return;
    final shiftId = _number(PetrolShiftsRepository.shiftOf(row)['id']);
    setState(() => _busy = true);
    try {
      final data = await _withProvider((id) => _repository.statement(
          shiftId: shiftId, providerId: id, branchId: widget.branchId));
      if (!context.mounted) return;
      final shift = PetrolShiftsRepository.shiftOf(data);
      final fills = (data['fills'] as List?)?.whereType<Map>() ?? const <Map>[];
      await showDialog<void>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: _heading(Icons.receipt_long_outlined,
              _t('كشف الوردية', 'Shift statement')),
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
                  _card(Wrap(spacing: 24, runSpacing: 12, children: [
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
                  ])),
                  if (shift['notes'] case final String notes
                      when notes.trim().isNotEmpty)
                    Text('${_t('الملاحظات', 'Notes')} · $notes'),
                  if (shift['rejectReason'] case final String reason
                      when reason.trim().isNotEmpty)
                    Text('${_t('سبب الرفض', 'Rejection reason')} · $reason'),
                  const Divider(color: AppColors.cardStroke),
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
            OutlinedButton(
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

  Widget _field(String label, String value, {bool highlighted = false}) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          Text(label,
              style: const TextStyle(
                  color: AppColors.textSecondary, fontSize: 12)),
          Text(value,
              style: TextStyle(
                color: highlighted
                    ? AppColors.darkorangeColor
                    : AppColors.darkColor,
                fontSize: highlighted ? 19 : 14,
                fontWeight: FontWeight.w600,
              )),
        ],
      );

  Widget _card(Widget child, {bool highlighted = false}) => Card(
        color: highlighted
            ? Color.alphaBlend(AppColors.orangeColor.withValues(alpha: .07),
                AppColors.whiteColor)
            : AppColors.whiteColor,
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        elevation: 0,
        shape: RoundedRectangleBorder(
          side: BorderSide(
              color: highlighted ? AppColors.pinkColor : AppColors.cardStroke),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Padding(padding: const EdgeInsets.all(16), child: child),
      );

  Widget _heading(IconData icon, String title) => Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.orangeColor.withValues(alpha: .10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppColors.darkorangeColor, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(title,
                style: const TextStyle(
                    color: AppColors.darkColor,
                    fontSize: 18,
                    fontWeight: FontWeight.w600)),
          ),
        ],
      );

  Widget _statusBadge(String label, Color tone) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: tone.withValues(alpha: .10),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(label,
            style: TextStyle(
                color: tone, fontSize: 12, fontWeight: FontWeight.w600)),
      );

  Widget _empty(IconData icon, String message) => _card(Row(
        children: [
          Icon(icon, size: 22, color: AppColors.textSecondary),
          const SizedBox(width: 12),
          Expanded(child: Text(message)),
        ],
      ));

  Widget _shiftRow(BuildContext context, Map<String, dynamic> row) {
    final shift = PetrolShiftsRepository.shiftOf(row);
    final status = _number(shift['status']);
    final cashDiff = num.tryParse('${shift['cashDiff']}');
    final hasDifference = cashDiff != null && cashDiff.abs() >= .01;
    final (statusText, tone) = switch (status) {
      0 => (_t('مفتوحة', 'Open'), AppColors.darkBlueColor),
      1 when hasDifference => (
          _t('فرق نقدي', 'Cash difference'),
          Colors.red.shade800
        ),
      1 => (
          _t('بانتظار الاعتماد', 'Pending approval'),
          AppColors.darkorangeColor
        ),
      2 => (_t('معتمدة', 'Approved'), Colors.green.shade800),
      3 => (_t('مرفوضة', 'Rejected'), Colors.red.shade800),
      _ => ('—', AppColors.textSecondary),
    };
    final branch = _branch(row);

    return _card(Column(
      spacing: 12,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 16,
          runSpacing: 8,
          children: [
            _field(_t('العامل', 'Attendant'), '${row['employeeName'] ?? '—'}'),
            _statusBadge(statusText, tone),
          ],
        ),
        Wrap(spacing: 24, runSpacing: 12, children: [
          _field(_t('الفرع', 'Branch'), branch.isEmpty ? '—' : branch),
          _field(_t('الوردية', 'Shift'),
              '${_date(shift['startDate'])} – ${_date(shift['endDate'])}'),
          _field(
              _t('عمليات صان', 'San fills'), '${shift['fillsCount'] ?? '—'}'),
          _field(_t('إجمالي صان', 'San total'), _money(shift['sanTotal'])),
          _field(_t('فرق النقد', 'Cash difference'), _money(shift['cashDiff'])),
        ]),
        const Divider(height: 1, color: AppColors.cardStroke),
        Wrap(
          alignment: WrapAlignment.end,
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
                onPressed: _busy ? null : () => _statement(context, row),
                icon: const Icon(Icons.receipt_long_outlined, size: 18),
                label: Text(_t('الكشف', 'Statement'))),
            if (status == 1)
              TextButton(
                  style: TextButton.styleFrom(
                      foregroundColor: Colors.red.shade800),
                  onPressed: _busy
                      ? null
                      : () => _decide(context, row, approve: false),
                  child: Text(_t('رفض', 'Reject'))),
            if (status == 1 || status == 3)
              FilledButton(
                  onPressed:
                      _busy ? null : () => _decide(context, row, approve: true),
                  child: Text(_t('اعتماد', 'Approve'))),
          ],
        ),
      ],
    ));
  }

  Widget _summaryView(PetrolSettlementSummary summary) {
    final commissionValue = summary.commissionValue;
    final commissionRule = commissionValue == null
        ? null
        : switch (summary.commissionType) {
            1 => '${NumberFormat.decimalPattern().format(commissionValue)}%',
            2 => '${_money(commissionValue)} ${_t('لكل طلب', 'per order')}',
            _ => null,
          };
    final entries = [
      if (summary.totalGross != null)
        (_t('إجمالي المبلغ', 'Gross amount'), _money(summary.totalGross)),
      if (summary.approvedUnsettledAmount != null)
        (
          _t('إجمالي معتمد لم يُسوَّ', 'Approved and unsettled'),
          _money(summary.approvedUnsettledAmount)
        ),
      if (summary.approvedUnsettledTax != null)
        (
          _t('ضريبة القيمة المضافة', 'VAT'),
          _money(summary.approvedUnsettledTax)
        ),
      if (summary.commission != null)
        (_t('عمولة صان', 'San commission'), _money(summary.commission)),
      if (commissionRule != null)
        (_t('طريقة احتساب العمولة', 'Commission rate'), commissionRule),
      if (summary.netPayable != null)
        (_t('صافي المبلغ المستحق', 'Net payable'), _money(summary.netPayable))
      else
        (
          _t('صافي التسوية القادمة', 'Next net settlement'),
          _money(summary.netToTransfer)
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        Text(
          widget.branchId > 0
              ? _t('ملخص التسوية لكل فروع المحطة',
                  'Settlement summary for all station branches')
              : _t('ملخص التسوية', 'Settlement summary'),
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        LayoutBuilder(
          builder: (_, constraints) {
            const gap = 12.0;
            final columns = ((constraints.maxWidth + gap) / (190 + gap))
                .floor()
                .clamp(1, entries.length);
            final width =
                (constraints.maxWidth - gap * (columns - 1)) / columns;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (var index = 0; index < entries.length; index++)
                  SizedBox(
                    width: width,
                    child: _card(
                      _field(entries[index].$1, entries[index].$2,
                          highlighted: index == entries.length - 1),
                      highlighted: index == entries.length - 1,
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _settlementEligibility() => FutureBuilder(
        future: _eligibility,
        builder: (_, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const LinearProgressIndicator();
          }
          if (snapshot.hasError) {
            return _error(snapshot.error, () => setState(_loadEligibility));
          }
          final eligibility = snapshot.requireData;
          return _card(Wrap(spacing: 24, runSpacing: 12, children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Text(_t('حالة التسوية', 'Settlement eligibility'),
                    style: const TextStyle(
                        color: AppColors.textSecondary, fontSize: 12)),
                _statusBadge(
                  eligibility.canSettle
                      ? _t('متاحة', 'Eligible')
                      : _t('غير متاحة', 'Ineligible'),
                  eligibility.canSettle
                      ? Colors.green.shade800
                      : AppColors.darkorangeColor,
                ),
              ],
            ),
            _field(_t('ورديات بانتظار الاعتماد', 'Shifts pending approval'),
                '${eligibility.pendingShifts}'),
          ]));
        },
      );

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
            return _empty(Icons.account_balance_wallet_outlined,
                _t('لا توجد تسويات للمزوّد', 'No provider settlements'));
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              Text(
                  _t('سجل تسويات المزوّد لكل الفروع',
                      'Provider settlement history across all branches'),
                  style: const TextStyle(fontWeight: FontWeight.w600)),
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
                      _money(settlement['netAmount']),
                      highlighted: true),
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
    final theme = Theme.of(context);
    final buttonShape =
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(10));
    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppColors.cardStroke),
    );
    return Theme(
      data: theme.copyWith(
        textTheme: theme.textTheme.apply(
          fontFamily: AppFonts.readexProFontFamily,
          bodyColor: AppColors.darkColor,
          displayColor: AppColors.darkColor,
        ),
        colorScheme: theme.colorScheme.copyWith(
          primary: AppColors.orangeColor,
          onPrimary: AppColors.whiteColor,
          surface: AppColors.whiteColor,
          onSurface: AppColors.darkColor,
          surfaceTint: Colors.transparent,
        ),
        dialogTheme: DialogThemeData(
          backgroundColor: AppColors.whiteColor,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: AppColors.cardStroke),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: AppColors.scaffoldColor,
          enabledBorder: inputBorder,
          border: inputBorder,
          focusedBorder: inputBorder.copyWith(
            borderSide:
                const BorderSide(color: AppColors.orangeColor, width: 1.5),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.orangeColor,
            foregroundColor: AppColors.whiteColor,
            shape: buttonShape,
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.darkorangeColor,
            side: const BorderSide(color: AppColors.cardStroke),
            shape: buttonShape,
          ),
        ),
        progressIndicatorTheme: ProgressIndicatorThemeData(
          color: AppColors.orangeColor,
          linearTrackColor: AppColors.orangeColor.withValues(alpha: .12),
        ),
      ),
      child: Builder(builder: _buildContent),
    );
  }

  Widget _filterChip(
          String label, bool selected, ValueChanged<bool>? onSelected) =>
      ChoiceChip(
        label: Text(label),
        labelStyle: TextStyle(
          color: selected ? AppColors.whiteColor : AppColors.darkColor,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
        ),
        selected: selected,
        showCheckmark: false,
        selectedColor: AppColors.orangeColor,
        backgroundColor: AppColors.whiteColor,
        disabledColor:
            selected ? AppColors.orangeColor : AppColors.greyColorSearch,
        side: BorderSide(
          color: selected ? Colors.transparent : AppColors.cardStroke,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        onSelected: onSelected,
      );

  Widget _buildContent(BuildContext context) {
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
          _card(Row(
            children: [
              Expanded(
                  child: _heading(Icons.local_gas_station_outlined,
                      _t('الورديات والتسوية', 'Shifts and settlement'))),
              const SizedBox(width: 8),
              IconButton.outlined(
                onPressed: _busy ? null : _refresh,
                tooltip: _t('تحديث', 'Refresh'),
                icon: const Icon(Icons.refresh_rounded),
                style: IconButton.styleFrom(
                  foregroundColor: AppColors.darkorangeColor,
                  side: const BorderSide(color: AppColors.cardStroke),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ],
          )),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 4, children: [
            for (final tab in tabs)
              _filterChip(
                tab.$2,
                !_showSettlement && _status == tab.$1,
                _busy
                    ? null
                    : (_) => setState(() {
                          _showSettlement = false;
                          _status = tab.$1;
                          _page = 1;
                          _loadShifts();
                        }),
              ),
            _filterChip(
              _t('التسويات', 'Settlements'),
              _showSettlement,
              _busy || _showSettlement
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
            _settlementEligibility(),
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
                      _empty(
                          Icons.schedule_rounded,
                          _t('لا توجد ورديات في هذا العرض',
                              'No shifts in this view')),
                    for (final row in result.rows) _shiftRow(context, row),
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
