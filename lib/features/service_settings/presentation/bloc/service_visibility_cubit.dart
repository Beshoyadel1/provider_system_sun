import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../../../../core/language/language_constant.dart';
import '../../../../core/theming/auth_local_storage.dart';
import '../../data/model/get_services_model/service_setting_model.dart';
import '../../data/repository/provider_service_assignments.dart';
import '../../data/repository/provider_working_services_repository.dart';

typedef ProviderAssignmentsLoader = Future<bool> Function({
  required int providerId,
  required int categoryId,
  required Set<int> serviceIds,
});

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
    this.assignments = const {},
  });

  final bool loading;
  final bool saving;
  final bool loadFailed;
  final ProviderWorkingServices? workingServices;
  final Map<int, bool?> assignments;

  bool isEnabled(int serviceId) =>
      workingServices?.allowsService(serviceId) == true;

  bool canChange(int serviceId) =>
      workingServices != null &&
      ProviderWorkingServices.supportsService(serviceId) &&
      !loading &&
      !saving &&
      !loadFailed &&
      (!isEnabled(serviceId) || assignments[serviceId] == false);
}

class ServiceVisibilityCubit extends Cubit<ServiceVisibilityState> {
  ServiceVisibilityCubit({
    Future<int?> Function()? providerIdLoader,
    Future<ProviderWorkingServices> Function(int) workingServicesLoader =
        getProviderWorkingServices,
    WorkingServiceUpdater workingServiceUpdater = updateProviderWorkingService,
    ProviderAssignmentsLoader assignmentsLoader = hasProviderServiceAssignments,
  })  : _providerIdLoader = providerIdLoader ?? _currentProviderId,
        _workingServicesLoader = workingServicesLoader,
        _workingServiceUpdater = workingServiceUpdater,
        _assignmentsLoader = assignmentsLoader,
        super(const ServiceVisibilityState());

  final Future<int?> Function() _providerIdLoader;
  final Future<ProviderWorkingServices> Function(int) _workingServicesLoader;
  final WorkingServiceUpdater _workingServiceUpdater;
  final ProviderAssignmentsLoader _assignmentsLoader;
  Map<int, Set<int>> _categories = {};
  int _request = 0;
  int? _session;
  int? _providerId;

  static Future<int?> _currentProviderId() async =>
      (await AuthLocalStorage.getUser())?.userid;

  static void assignmentsChanged() {
    final services = GetIt.I;
    if (services.isRegistered<ServiceVisibilityCubit>()) {
      unawaited(services<ServiceVisibilityCubit>().refresh());
    }
  }

  Future<void> loadCatalog(List<ServiceSettingModel> catalog) {
    _categories = groupServiceIdsByCategory(catalog);
    return refresh();
  }

  Future<void> refresh() async {
    if (isClosed || state.saving || _categories.isEmpty) return;
    final request = ++_request;
    final session = AuthLocalStorage.sessionRevision;
    final previous = _session == session ? state.workingServices : null;
    emit(ServiceVisibilityState(workingServices: previous, loading: true));
    try {
      final providerId = await _providerIdLoader();
      if (!_isCurrent(request, session)) return;
      if (providerId == null || providerId <= 0)
        throw StateError('Provider is required');
      final policy = await _workingServicesLoader(providerId);
      if (!_isCurrent(request, session)) return;
      _providerId = providerId;
      _session = session;
      await _loadAssignments(providerId, policy, request, session);
    } catch (_) {
      if (_isCurrent(request, session)) {
        emit(ServiceVisibilityState(
            workingServices: previous, loadFailed: true));
      }
    }
  }

  Future<void> _loadAssignments(int providerId, ProviderWorkingServices policy,
      int request, int session) async {
    emit(ServiceVisibilityState(workingServices: policy, loading: true));
    final categories = _categories.entries.where((category) =>
        ProviderWorkingServices.supportsService(category.key) &&
        policy.allowsService(category.key));
    final entries = await Future.wait(categories.map((category) async {
      try {
        final assigned = await _assignmentsLoader(
          providerId: providerId,
          categoryId: category.key,
          serviceIds: category.value,
        );
        return MapEntry<int, bool?>(category.key, assigned);
      } catch (_) {
        return MapEntry<int, bool?>(category.key, null);
      }
    }));
    if (_isCurrent(request, session)) {
      emit(ServiceVisibilityState(
        workingServices: policy,
        assignments: Map.unmodifiable(Map.fromEntries(entries)),
      ));
    }
  }

  Future<String?> setEnabled(int serviceId, bool enabled) async {
    final providerId = _providerId;
    final session = AuthLocalStorage.sessionRevision;
    if (isClosed ||
        providerId == null ||
        _session != session ||
        !_categories.containsKey(serviceId) ||
        !state.canChange(serviceId)) {
      return AppLanguageKeys.serviceVisibilitySaveFailed;
    }
    if (state.isEnabled(serviceId) == enabled) return null;
    final previous = state;
    final request = ++_request;
    emit(ServiceVisibilityState(
      workingServices: previous.workingServices,
      assignments: previous.assignments,
      saving: true,
    ));
    try {
      final updated =
          await _workingServiceUpdater(providerId, serviceId, enabled);
      if (_isCurrent(request, session)) {
        await _loadAssignments(providerId, updated, request, session);
      }
      return null;
    } catch (error) {
      if (_isCurrent(request, session)) emit(previous);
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
    _categories = {};
    emit(const ServiceVisibilityState());
  }
}
