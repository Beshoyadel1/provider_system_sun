import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/language/language_constant.dart';
import '../../../../core/theming/auth_local_storage.dart';
import '../../data/repository/provider_working_services_repository.dart';

typedef WorkingServiceUpdater = Future<ProviderWorkingServices> Function(
  int providerId,
  int serviceId,
  bool enabled,
);

class ServiceVisibilityState {
  const ServiceVisibilityState({
    this.loading = false,
    this.saving = false,
    this.loadFailed = false,
    this.workingServices,
  });

  final bool loading;
  final bool saving;
  final bool loadFailed;
  final ProviderWorkingServices? workingServices;

  bool isEnabled(int serviceId) =>
      workingServices?.allowsService(serviceId) == true;

  bool canChange(int serviceId) =>
      workingServices != null &&
      ProviderWorkingServices.supportsService(serviceId) &&
      !loading &&
      !saving &&
      !loadFailed;
}

class ServiceVisibilityCubit extends Cubit<ServiceVisibilityState> {
  ServiceVisibilityCubit({
    Future<int?> Function()? providerIdLoader,
    Future<ProviderWorkingServices> Function(int) workingServicesLoader =
        getProviderWorkingServices,
    WorkingServiceUpdater workingServiceUpdater = updateProviderWorkingService,
  })  : _providerIdLoader = providerIdLoader ?? _currentProviderId,
        _workingServicesLoader = workingServicesLoader,
        _workingServiceUpdater = workingServiceUpdater,
        super(const ServiceVisibilityState());

  final Future<int?> Function() _providerIdLoader;
  final Future<ProviderWorkingServices> Function(int) _workingServicesLoader;
  final WorkingServiceUpdater _workingServiceUpdater;
  int _request = 0;
  int? _session;
  int? _providerId;

  static Future<int?> _currentProviderId() async {
    final user = await AuthLocalStorage.getUser();
    final id = user?.providerDetails?.id;
    return id != null && id > 0 ? id : user?.userid;
  }

  Future<void> refresh() async {
    if (isClosed || state.saving) return;
    final request = ++_request;
    final session = AuthLocalStorage.sessionRevision;
    final previous = _session == session ? state.workingServices : null;
    emit(ServiceVisibilityState(workingServices: previous, loading: true));
    try {
      final providerId = await _providerIdLoader();
      if (!_isCurrent(request, session)) return;
      if (providerId == null || providerId <= 0) {
        throw StateError('Provider is required');
      }
      final policy = await _workingServicesLoader(providerId);
      if (!_isCurrent(request, session)) return;
      _providerId = providerId;
      _session = session;
      emit(ServiceVisibilityState(workingServices: policy));
    } catch (_) {
      if (_isCurrent(request, session)) {
        emit(ServiceVisibilityState(
            workingServices: previous, loadFailed: true));
      }
    }
  }

  Future<String?> setEnabled(int serviceId, bool enabled) async {
    final providerId = _providerId;
    final session = AuthLocalStorage.sessionRevision;
    if (isClosed ||
        providerId == null ||
        _session != session ||
        !state.canChange(serviceId)) {
      return AppLanguageKeys.serviceVisibilitySaveFailed;
    }
    if (state.isEnabled(serviceId) == enabled) return null;
    final previous = state;
    final request = ++_request;
    emit(ServiceVisibilityState(
      workingServices: previous.workingServices,
      saving: true,
    ));
    try {
      final updated =
          await _workingServiceUpdater(providerId, serviceId, enabled);
      if (_isCurrent(request, session)) {
        emit(ServiceVisibilityState(workingServices: updated));
      }
      return null;
    } catch (error) {
      if (!_isCurrent(request, session)) return null;
      emit(previous);
      if (error is DioException) {
        final data = error.response?.data;
        return (data is Map ? data['message']?.toString() : null) ??
            AppLanguageKeys.serviceVisibilitySaveFailed;
      }
      return error is Exception
          ? error.toString().replaceFirst('Exception: ', '')
          : AppLanguageKeys.serviceVisibilitySaveFailed;
    }
  }

  bool _isCurrent(int request, int session) =>
      !isClosed &&
      request == _request &&
      AuthLocalStorage.isCurrentSession(session);

  void reset() {
    _request++;
    _session = null;
    _providerId = null;
    emit(const ServiceVisibilityState());
  }
}
