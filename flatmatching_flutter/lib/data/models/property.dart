// import 'package:flutter/material.dart';

class Property {
  final String id;
  final String flatNo;
  final int bhkType;
  final int rent;
  final int sft;
  final String facing;
  final String location;
  final String communityName;
  final String furnishingType;
  final bool available;
  final String? availableFrom;
  final int balconies;
  final int? floor;
  final String? ownerName;
  final String? phone;
  final String? agent;
  final String? notes;
  final int? sNo;
  final String? dealStatus;

  Property({
    required this.id,
    required this.flatNo,
    required this.bhkType,
    required this.rent,
    required this.sft,
    required this.facing,
    required this.location,
    required this.communityName,
    required this.furnishingType,
    required this.available,
    this.availableFrom,
    required this.balconies,
    this.floor,
    this.ownerName,
    this.phone,
    this.agent,
    this.notes,
    this.sNo,
    this.dealStatus,
  });

  factory Property.fromJson(Map<String, dynamic> json) {
    return Property(
      id: json['id'],
      flatNo: json['flat_no'],
      bhkType: json['bhk_type'],
      rent: json['rent'],
      sft: json['sft'],
      facing: json['facing'] ?? '',
      location: json['location'] ?? '',
      communityName: json['community_name'] ?? '',
      furnishingType: json['furnishing_type'] ?? '',
      available: json['available'] ?? true,
      availableFrom: json['available_from'],
      balconies: json['Balconies'] ?? 0,
      floor: json['floor'],
      ownerName: json['owner_name'],
      phone: json['phone'],
      agent: json['agent'],
      notes: json['notes'],
      sNo: json['s_no'],
      dealStatus: json['deal_status'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'flat_no': flatNo,
      'bhk_type': bhkType,
      'rent': rent,
      'sft': sft,
      'facing': facing,
      'location': location,
      'community_name': communityName,
      'furnishing_type': furnishingType,
      'available': available,
      'available_from': availableFrom,
      'Balconies': balconies,
      'floor': floor,
      'owner_name': ownerName,
      'phone': phone,
      'agent': agent,
      'notes': notes,
      's_no': sNo,
      'deal_status': dealStatus,
    };
  }
}
