class GetProviderHarageSalesChartRequest {
  final int? providerId;
  final String? startDate;
  final String? endDate;
  final int? branchId;

  GetProviderHarageSalesChartRequest({
     this.providerId,
     this.startDate,
     this.endDate,
     this.branchId,
  });

  Map<String, dynamic> toJson() {
    return {
      "providerId": providerId??0,
      if (startDate?.isNotEmpty == true) "startDate": startDate,
      if (endDate?.isNotEmpty == true) "endDate": endDate,
      if ((branchId ?? 0) > 0) "branchId": branchId,
    };
  }
}