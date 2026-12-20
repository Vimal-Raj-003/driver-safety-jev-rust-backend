import 'package:material_ui/material_ui.dart';

enum MonitoringStatus {
  normal,
  drowsy,
  distracted,
  accident,
}

enum HistoryViewState {
  loaded,
  loading,
  empty,
}

class EmergencyContact {
  final String id;
  final String name;
  final String relation;
  final String phone;
  final bool isPrimary;

  const EmergencyContact({
    required this.id,
    required this.name,
    required this.relation,
    required this.phone,
    this.isPrimary = false,
  });

  EmergencyContact copyWith({
    String? id,
    String? name,
    String? relation,
    String? phone,
    bool? isPrimary,
  }) {
    return EmergencyContact(
      id: id ?? this.id,
      name: name ?? this.name,
      relation: relation ?? this.relation,
      phone: phone ?? this.phone,
      isPrimary: isPrimary ?? this.isPrimary,
    );
  }
}

class DriverProfile {
  final String fullName;
  final String mobile;
  final String email;
  final String vehicleType;
  final String vehicleNumber;
  final String vehicleModel;
  final int avatarIndex;
  final bool faceRegistered;
  final String faceRegisteredAt;

  const DriverProfile({
    required this.fullName,
    required this.mobile,
    required this.email,
    required this.vehicleType,
    required this.vehicleNumber,
    required this.vehicleModel,
    this.avatarIndex = 0,
    this.faceRegistered = false,
    this.faceRegisteredAt = 'Not verified yet',
  });

  String get firstName {
    final trimmed = fullName.trim();
    if (trimmed.isEmpty) return 'Driver';
    final parts = trimmed.split(RegExp(r'\s+'));
    return parts.isEmpty || parts.first.isEmpty ? 'Driver' : parts.first;
  }

  String get avatarInitial {
    final trimmed = fullName.trim();
    if (trimmed.isEmpty) return 'D';
    return trimmed[0].toUpperCase();
  }

  DriverProfile copyWith({
    String? fullName,
    String? mobile,
    String? email,
    String? vehicleType,
    String? vehicleNumber,
    String? vehicleModel,
    int? avatarIndex,
    bool? faceRegistered,
    String? faceRegisteredAt,
  }) {
    return DriverProfile(
      fullName: fullName ?? this.fullName,
      mobile: mobile ?? this.mobile,
      email: email ?? this.email,
      vehicleType: vehicleType ?? this.vehicleType,
      vehicleNumber: vehicleNumber ?? this.vehicleNumber,
      vehicleModel: vehicleModel ?? this.vehicleModel,
      avatarIndex: avatarIndex ?? this.avatarIndex,
      faceRegistered: faceRegistered ?? this.faceRegistered,
      faceRegisteredAt: faceRegisteredAt ?? this.faceRegisteredAt,
    );
  }
}

class TripAlertEvent {
  final String timeLabel;
  final String title;
  final String description;
  final MonitoringStatus type;

  const TripAlertEvent({
    required this.timeLabel,
    required this.title,
    required this.description,
    required this.type,
  });
}

class TripRecord {
  final String id;
  final String title;
  final String fromLocation;
  final String toLocation;
  final String dateLabel;
  final double distanceKm;
  final int durationMinutes;
  final int safetyScore;
  final int avgSpeedKmh;
  final int drowsinessCount;
  final int distractionCount;
  final List<TripAlertEvent> events;

  const TripRecord({
    required this.id,
    required this.title,
    required this.fromLocation,
    required this.toLocation,
    required this.dateLabel,
    required this.distanceKm,
    required this.durationMinutes,
    required this.safetyScore,
    required this.avgSpeedKmh,
    required this.drowsinessCount,
    required this.distractionCount,
    required this.events,
  });

  int get totalAlerts => drowsinessCount + distractionCount;

  String get ratingLabel {
    if (safetyScore >= 90) return 'Excellent Drive!';
    if (safetyScore >= 80) return 'Great Drive!';
    if (safetyScore >= 70) return 'Good Drive';
    return 'Needs Attention';
  }

  Color get scoreColor {
    if (safetyScore >= 85) return const Color(0xFF10B981);
    if (safetyScore >= 70) return const Color(0xFFF59E0B);
    return const Color(0xFFEF4444);
  }
}

class NearbyPlace {
  final String name;
  final String category;
  final String distance;
  final String phone;
  final IconData icon;
  final Color color;

  const NearbyPlace({
    required this.name,
    required this.category,
    required this.distance,
    required this.phone,
    required this.icon,
    required this.color,
  });
}
