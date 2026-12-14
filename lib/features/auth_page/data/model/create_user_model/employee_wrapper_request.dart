import 'package:sun_web_system/core/api/api_json.dart';
import 'package:sun_web_system/features/employee/data/model/employee_model/employee_model.dart';


class EmployeeWrapperRequest {
  final EmployeeModel? employeeDetails;
  final List<int> serviceIds;
  final EmployeePermissionsModel? permissions;

  const EmployeeWrapperRequest({
    this.employeeDetails,
    this.serviceIds = const [],
    this.permissions,
  });

  factory EmployeeWrapperRequest.fromJson(dynamic json) {
    if (json == null || json is! Map) {
      return const EmployeeWrapperRequest();
    }
    json = ApiJson.object(json);

    // =========================================================
    // EMPLOYEE DETAILS
    // =========================================================

    EmployeeModel? employee;

    final employeeJson = json["employeeDetails"];

    if (employeeJson is Map) {
      employee = EmployeeModel.fromJson(
        Map<String, dynamic>.from(employeeJson),
      );
    }

    // =========================================================
    // SERVICE IDS
    // =========================================================

    final List<int> services = [];

    final servicesJson = json["serviceIds"];

    if (servicesJson is List) {
      for (final item in servicesJson) {
        final value = item is int
            ? item
            : int.tryParse(item.toString());

        if (value != null) {
          services.add(value);
        }
      }
    }

    // =========================================================
    // PERMISSIONS
    // =========================================================

    EmployeePermissionsModel? permissions;

    final permissionsJson = json["permissions"];

    if (permissionsJson is Map) {
      permissions = EmployeePermissionsModel.fromJson(
        Map<String, dynamic>.from(permissionsJson),
      );
    }

    return EmployeeWrapperRequest(
      employeeDetails: employee,
      serviceIds: services,
      permissions: permissions,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (employeeDetails != null)
        "employeeDetails": employeeDetails!.toJson(),

      "serviceIds": serviceIds,

      if (permissions != null)
        "permissions": permissions!.toJson(),
    };
  }

  EmployeeWrapperRequest copyWith({
    EmployeeModel? employeeDetails,
    List<int>? serviceIds,
    EmployeePermissionsModel? permissions,
  }) {
    return EmployeeWrapperRequest(
      employeeDetails:
      employeeDetails ?? this.employeeDetails,
      serviceIds:
      serviceIds ?? this.serviceIds,
      permissions:
      permissions ?? this.permissions,
    );
  }

  @override
  String toString() {
    return '''
EmployeeWrapperRequest(
  employeeDetails: $employeeDetails,
  serviceIds: $serviceIds,
  permissions: $permissions
)
''';
  }
}

class EmployeePermissionsModel {
  final int? employeeid;

  final bool? acceptallorders;
  final bool? acceptAndRefuseAndAssignOrders;

  final bool? harage;
  final bool? maintenanceandinternalservices;
  final bool? mobileservices;
  final bool? spareparts;
  final bool? servicepackage;
  final bool? petrol;
  final bool? cancelPetrolFill;

  const EmployeePermissionsModel({
    this.employeeid,
    this.acceptallorders,
    this.acceptAndRefuseAndAssignOrders,
    this.harage,
    this.maintenanceandinternalservices,
    this.mobileservices,
    this.spareparts,
    this.servicepackage,
    this.petrol,
    this.cancelPetrolFill,
  });

  // =========================================================
  // PARSERS
  // =========================================================

  static int? _toInt(dynamic value) {
    if (value == null) return null;

    if (value is int) {
      return value;
    }

    return int.tryParse(
      value.toString(),
    );
  }

  static bool? _toBool(dynamic value) {
    if (value == null) return null;

    if (value is bool) {
      return value;
    }

    if (value is int) {
      if (value == 1) return true;
      if (value == 0) return false;
    }

    if (value is String) {
      final normalized =
      value.trim().toLowerCase();

      if (normalized == 'true' ||
          normalized == '1') {
        return true;
      }

      if (normalized == 'false' ||
          normalized == '0') {
        return false;
      }
    }

    return null;
  }

  // =========================================================
  // FROM JSON
  // =========================================================

  factory EmployeePermissionsModel.fromJson(
      Map<String, dynamic> json,
      ) {
    json = ApiJson.object(json);
    return EmployeePermissionsModel(
      employeeid: _toInt(
        json["employeeid"],
      ),

      acceptallorders: _toBool(
        json["acceptallorders"],
      ),

      acceptAndRefuseAndAssignOrders: _toBool(
        json["acceptandrefuseandassignorders"],
      ),

      harage: _toBool(
        json["harage"],
      ),

      maintenanceandinternalservices: _toBool(
        json["maintenanceandinternalservices"],
      ),

      mobileservices: _toBool(
        json["mobileservices"],
      ),

      spareparts: _toBool(
        json["spareparts"],
      ),

      servicepackage: _toBool(
        json["servicepackage"],
      ),

      petrol: _toBool(
        json["petrol"],
      ),
      cancelPetrolFill: _toBool(json["cancelpetrolfill"]),
    );
  }

  // =========================================================
  // TO JSON
  // =========================================================

  Map<String, dynamic> toJson() {
    return {
      if (employeeid != null)
        "employeeid": employeeid,

      if (acceptallorders != null)
        "acceptallorders": acceptallorders,

      if (acceptAndRefuseAndAssignOrders != null)
        "acceptandrefuseandassignorders": acceptAndRefuseAndAssignOrders,

      if (harage != null)
        "harage": harage,

      if (maintenanceandinternalservices != null)
        "maintenanceandinternalservices":
        maintenanceandinternalservices,

      if (mobileservices != null)
        "mobileservices": mobileservices,

      if (spareparts != null)
        "spareparts": spareparts,

      if (servicepackage != null)
        "servicepackage": servicepackage,

      if (petrol != null)
        "petrol": petrol,
      if (cancelPetrolFill != null) "cancelpetrolfill": cancelPetrolFill,
    };
  }

  // =========================================================
  // COPY WITH
  // =========================================================

  EmployeePermissionsModel copyWith({
    int? employeeid,
    bool? acceptallorders,
    bool? acceptAndRefuseAndAssignOrders,
    bool? harage,
    bool? maintenanceandinternalservices,
    bool? mobileservices,
    bool? spareparts,
    bool? servicepackage,
    bool? petrol,
    bool? cancelPetrolFill,
  }) {
    return EmployeePermissionsModel(
      employeeid:
      employeeid ?? this.employeeid,

      acceptallorders:
      acceptallorders ??
          this.acceptallorders,

      acceptAndRefuseAndAssignOrders:
          acceptAndRefuseAndAssignOrders ?? this.acceptAndRefuseAndAssignOrders,

      harage:
      harage ?? this.harage,

      maintenanceandinternalservices:
      maintenanceandinternalservices ??
          this.maintenanceandinternalservices,

      mobileservices:
      mobileservices ??
          this.mobileservices,

      spareparts:
      spareparts ??
          this.spareparts,

      servicepackage:
      servicepackage ??
          this.servicepackage,

      petrol:
      petrol ?? this.petrol,
      cancelPetrolFill: cancelPetrolFill ?? this.cancelPetrolFill,
    );
  }

  @override
  String toString() {
    return '''
EmployeePermissionsModel(
  employeeid: $employeeid,
  acceptallorders: $acceptallorders,
  acceptAndRefuseAndAssignOrders: $acceptAndRefuseAndAssignOrders,
  harage: $harage,
  maintenanceandinternalservices: $maintenanceandinternalservices,
  mobileservices: $mobileservices,
  spareparts: $spareparts,
  servicepackage: $servicepackage,
  petrol: $petrol
)
''';
  }
}
