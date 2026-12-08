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

  Future<Map<String, dynamic>> summary(int providerId) async =>
      _get('GetProviderPetrolSummary', {'providerId': providerId});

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
    Future<Map<String, dynamic>> fetch(int number) =>
        _get('GetProviderShifts', {
          'providerId': providerId,
          if (status != null) 'status': status,
          'page': number,
          'pageSize': branchId > 0 ? 100 : pageSize,
        });

    if (branchId <= 0) {
      final response = await fetch(page);
      return (
        rows: _rows(response['data']),
        pageCount: _int(response['pageCount']),
      );
    }

    // The bundled endpoint pages by station and status. Apply branch scope
    // before paginating visible rows so a page never hides matching shifts.
    final rows = <Map<String, dynamic>>[];
    var serverPage = 1;
    var pageCount = 1;
    do {
      final response = await fetch(serverPage++);
      rows.addAll(_rows(response['data']).where((row) {
        return _int(shiftOf(row)['branchId']) == branchId;
      }));
      pageCount = _int(response['pageCount']);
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
      if (rejectionReason != null) 'REASON': rejectionReason,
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
        json['success'] == false) {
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

class PetrolShiftsException implements Exception {
  const PetrolShiftsException([this.message]);

  final String? message;
}
