import 'package:sun_web_system/core/api/api_json.dart';
import 'package:sun_web_system/core/api/dio_function/api_constants.dart';
import 'package:sun_web_system/core/api/dio_function/dio_controller.dart';
import 'package:sun_web_system/core/theming/auth_local_storage.dart';

class PetrolShiftsRepository {
  const PetrolShiftsRepository();

  static const pageSize = 20;
  static const _base = '${ApiConfig.baseUrlApi}/PetrolShift';

  Future<int> providerId() async {
    final user = await AuthLocalStorage.getUser();
    final id = user?.providerDetails?.id;
    // Older sessions use the provider account ID, as do employee assignments.
    return id != null && id > 0 ? id : user?.userid ?? 0;
  }

  Future<PetrolSettlementSummary> summary(int providerId) async =>
      PetrolSettlementSummary.fromJson(
        await _get('GetProviderPetrolSummary', {'providerId': providerId}),
      );

  Future<({bool canSettle, int pendingShifts})> settlementEligibility(
      int providerId) async {
    final data = await _get('CanSettle', {'providerId': providerId});
    final canSettle = data['canSettle'];
    final pendingShifts = int.tryParse('${data['pendingShifts']}');
    if (canSettle is! bool || pendingShifts == null || pendingShifts < 0) {
      throw const PetrolShiftsException();
    }
    return (canSettle: canSettle, pendingShifts: pendingShifts);
  }

  Future<List<Map<String, dynamic>>> settlements(int providerId) async {
    final response = await Network.getDataWithParams(
      {'providerId': providerId},
      '${ApiConfig.baseUrlApi}/Settlement/GetProviderSettlements',
    );
    return _rows(_unwrap(response.statusCode, response.data));
  }

  Future<({List<Map<String, dynamic>> rows, int pageCount})> shifts({
    required int providerId,
    required int branchId,
    required int page,
    int? status,
  }) async {
    Future<({List<Map<String, dynamic>> rows, int pageCount})> fetch(
        int number) async {
      final data = await _get('GetProviderShifts', {
        'providerId': providerId,
        if (status != null) 'status': status,
        'page': number,
        'pageSize': pageSize,
      });
      final rows = _rows(data['data'] ?? data['items']);
      final totalCount = int.tryParse('${data['totalCount']}');
      final responsePageSize = _int(data['pageSize']);
      final effectivePageSize =
          responsePageSize > 0 ? responsePageSize : pageSize;
      final pages = totalCount != null && totalCount >= 0
          ? (totalCount / effectivePageSize).ceil()
          : _int(data['pageCount'] ?? data['totalPages']);
      return (rows: rows, pageCount: pages);
    }

    if (branchId <= 0) {
      return fetch(page);
    }

    // The bundled endpoint pages by station and status. Apply branch scope
    // before paginating visible rows so a page never hides matching shifts.
    final rows = <Map<String, dynamic>>[];
    var serverPage = 1;
    var pageCount = 1;
    do {
      final response = await fetch(serverPage++);
      rows.addAll(response.rows.where((row) {
        return _int(shiftOf(row)['branchId']) == branchId;
      }));
      pageCount = response.pageCount;
    } while (serverPage <= pageCount);

    return (
      rows: rows.skip((page - 1) * pageSize).take(pageSize).toList(),
      pageCount: (rows.length / pageSize).ceil(),
    );
  }

  Future<Map<String, dynamic>> statement({
    required int shiftId,
    required int providerId,
    required int branchId,
  }) async {
    final data = await _get('GetShiftStatement', {'shiftId': shiftId});
    final shift = shiftOf(data);
    if (_int(shift['id']) != shiftId ||
        _int(shift['provid']) != providerId ||
        (branchId > 0 && _int(shift['branchId']) != branchId)) {
      throw const PetrolShiftsException();
    }
    return data;
  }

  Future<void> decide({
    required int shiftId,
    required int providerId,
    String? rejectionReason,
  }) async {
    final action = rejectionReason == null ? 'ApproveShift' : 'RejectShift';
    final response = await Network.postDataWithBody({
      'SHIFTID': shiftId,
      'PROVIDERID': providerId,
      'REASON': rejectionReason ?? '',
    }, '$_base/$action');
    _unwrap(response.statusCode, response.data);
  }

  Future<Map<String, dynamic>> _get(
      String action, Map<String, dynamic> query) async {
    final response = await Network.getDataWithParams(query, '$_base/$action');
    final data = _unwrap(response.statusCode, response.data);
    if (data is Map) return ApiJson.object(data);
    throw const PetrolShiftsException();
  }

  Object? _unwrap(int? status, Object? body) {
    final json = body is Map ? ApiJson.object(body) : <String, dynamic>{};
    if (status == null ||
        status < 200 ||
        status >= 300 ||
        json['success'] != true) {
      throw PetrolShiftsException(json['message']?.toString());
    }
    return json['data'];
  }

  static List<Map<String, dynamic>> _rows(Object? value) {
    if (value is! List) throw const PetrolShiftsException();
    return value.whereType<Map>().map(ApiJson.object).toList();
  }

  static Map<String, dynamic> shiftOf(Map<String, dynamic> row) {
    final shift = row['shift'];
    if (shift is Map) return ApiJson.object(shift);
    throw const PetrolShiftsException();
  }

  static int _int(Object? value) => int.tryParse('$value') ?? 0;
}

class PetrolSettlementSummary {
  const PetrolSettlementSummary({
    this.totalGross,
    this.commission,
    this.commissionValue,
    this.commissionType,
    this.netPayable,
    this.approvedUnsettledAmount,
    this.approvedUnsettledTax,
    this.netToTransfer,
  });

  final num? totalGross;
  final num? commission;
  final num? commissionValue;
  final int? commissionType;
  final num? netPayable;
  final num? approvedUnsettledAmount;
  final num? approvedUnsettledTax;
  final num? netToTransfer;

  factory PetrolSettlementSummary.fromJson(Map<String, dynamic> data) {
    num? amount(String key) => num.tryParse('${data[key]}');
    final summary = PetrolSettlementSummary(
      totalGross: amount('totalGross'),
      commission: amount('commission'),
      commissionValue: amount('commissionValue'),
      commissionType: int.tryParse('${data['commissionType']}'),
      netPayable: amount('netPayable'),
      approvedUnsettledAmount: amount('approvedUnsettledAmount'),
      approvedUnsettledTax: amount('approvedUnsettledTax'),
      netToTransfer: amount('netToTransfer'),
    );
    if (summary.netPayable == null && summary.netToTransfer == null) {
      throw const PetrolShiftsException();
    }
    return summary;
  }
}

class PetrolShiftsException implements Exception {
  const PetrolShiftsException([this.message]);

  final String? message;
}
