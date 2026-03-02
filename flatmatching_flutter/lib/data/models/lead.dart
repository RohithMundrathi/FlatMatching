// import 'package:flutter/material.dart';

class Lead {
  final String id;
  final String name;
  final String? phone;
  final String? occupation;
  final List<String> preferredLocations;
  final int bhkType;
  final int budgetMin;
  final int budgetMax;
  final String furnishingType;
  final String? moveInDate;
  final bool petFriendly;
  final String? tenantType;
  final String? status;
  final String? updatedAt;
  final int? sNo;
  final String? dealStatus;

  Lead({
    required this.id,
    required this.name,
    this.phone,
    this.occupation,
    required this.preferredLocations,
    required this.bhkType,
    required this.budgetMin,
    required this.budgetMax,
    required this.furnishingType,
    this.moveInDate,
    required this.petFriendly,
    this.tenantType,
    this.status,
    this.updatedAt,
    this.sNo,
    this.dealStatus,
  });

  factory Lead.fromJson(Map<String, dynamic> json) {
    return Lead(
      id: json['id'],
      name: json['name'],
      phone: json['phone'],
      occupation: json['occupation'],
      preferredLocations: List<String>.from(json['preferred_locations'] ?? []),
      bhkType: json['bhk_type'] ?? 2,
      budgetMin: json['budget_min'] ?? 0,
      budgetMax: json['budget_max'] ?? 0,
      furnishingType: json['furnishing_type'] ?? '',
      moveInDate: json['move_in_date'],
      petFriendly: json['pet_friendly'] ?? false,
      tenantType: json['tenant_type'],
      status: json['status'],
      updatedAt: json['updated_at'],
      sNo: json['s_no'],
      dealStatus: json['deal_status'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'occupation': occupation,
      'preferred_locations': preferredLocations,
      'bhk_type': bhkType,
      'budget_min': budgetMin,
      'budget_max': budgetMax,
      'furnishing_type': furnishingType,
      'move_in_date': moveInDate,
      'pet_friendly': petFriendly,
      'tenant_type': tenantType,
      'status': status,
      'updated_at': updatedAt,
      's_no': sNo,
      'deal_status': dealStatus,
    };
  }
}
