class PlatformSettingsModel {
  final String settingId;
  final int commissionPercentage;
  final double minWithdrawalAmount;
  final int cancellationHoursBefore;
  final int maxCallDurationMinutes;
  final bool enableCallRecording;
  final bool allowCallAtAnyTime;
  final bool deactivateCallOption;

  PlatformSettingsModel({
    required this.settingId,
    required this.commissionPercentage,
    required this.minWithdrawalAmount,
    required this.cancellationHoursBefore,
    required this.maxCallDurationMinutes,
    required this.enableCallRecording,
    required this.allowCallAtAnyTime,
    required this.deactivateCallOption,
  });

  Map<String, dynamic> toMap() {
    return {
      'setting_id': settingId,
      'commission_percentage': commissionPercentage,
      'min_withdrawal_amount': minWithdrawalAmount,
      'cancellation_hours_before': cancellationHoursBefore,
      'max_call_duration_minutes': maxCallDurationMinutes,
      'enable_call_recording': enableCallRecording,
      'allow_call_at_any_time': allowCallAtAnyTime,
      'deactivate_call_option': deactivateCallOption,
    };
  }

  factory PlatformSettingsModel.fromMap(Map<String, dynamic> map) {
    return PlatformSettingsModel(
      settingId: map['setting_id'] ?? 'platform_config',
      commissionPercentage: map['commission_percentage']?.toInt() ?? 20,
      minWithdrawalAmount: (map['min_withdrawal_amount'] as num?)?.toDouble() ?? 1000.0,
      cancellationHoursBefore: map['cancellation_hours_before']?.toInt() ?? 2,
      maxCallDurationMinutes: map['max_call_duration_minutes']?.toInt() ?? 60,
      enableCallRecording: map['enable_call_recording'] ?? true,
      allowCallAtAnyTime: map['allow_call_at_any_time'] ?? false,
      deactivateCallOption: map['deactivate_call_option'] ?? false,
    );
  }

  PlatformSettingsModel copyWith({
    String? settingId,
    int? commissionPercentage,
    double? minWithdrawalAmount,
    int? cancellationHoursBefore,
    int? maxCallDurationMinutes,
    bool? enableCallRecording,
    bool? allowCallAtAnyTime,
    bool? deactivateCallOption,
  }) {
    return PlatformSettingsModel(
      settingId: settingId ?? this.settingId,
      commissionPercentage: commissionPercentage ?? this.commissionPercentage,
      minWithdrawalAmount: minWithdrawalAmount ?? this.minWithdrawalAmount,
      cancellationHoursBefore: cancellationHoursBefore ?? this.cancellationHoursBefore,
      maxCallDurationMinutes: maxCallDurationMinutes ?? this.maxCallDurationMinutes,
      enableCallRecording: enableCallRecording ?? this.enableCallRecording,
      allowCallAtAnyTime: allowCallAtAnyTime ?? this.allowCallAtAnyTime,
      deactivateCallOption: deactivateCallOption ?? this.deactivateCallOption,
    );
  }
}
