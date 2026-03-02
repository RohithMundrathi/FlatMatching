class Agent {
  final String id;
  final String name;
  final String email;
  final String? phone;
  final String status;
  final String createdAt;
  final String? role;

  // Subscription related (merged in the page logic usually)
  final String? subscriptionId;
  final String? subscriptionStatus;
  final String? billingCycle;
  final String? startDate;
  final String? endDate;
  final int? daysRemaining;
  final String? planName;

  Agent({
    required this.id,
    required this.name,
    required this.email,
    this.phone,
    required this.status,
    required this.createdAt,
    this.role,
    this.subscriptionId,
    this.subscriptionStatus,
    this.billingCycle,
    this.startDate,
    this.endDate,
    this.daysRemaining,
    this.planName,
  });

  factory Agent.fromMergedJson(Map<String, dynamic> json) {
    return Agent(
      id: json['id'],
      name: json['name'],
      email: json['email'],
      phone: json['phone'],
      status: json['status'],
      createdAt: json['created_at'],
      role: json['role'],
      subscriptionId: json['subscription_id'],
      subscriptionStatus: json['subscription_status'],
      billingCycle: json['billing_cycle'],
      startDate: json['start_date'],
      endDate: json['end_date'],
      daysRemaining: json['days_remaining'],
      planName: json['plan_name'],
    );
  }
}

class SubscriptionPlan {
  final String id;
  final String name;

  SubscriptionPlan({required this.id, required this.name});

  factory SubscriptionPlan.fromJson(Map<String, dynamic> json) {
    return SubscriptionPlan(
      id: json['id'],
      name: json['name'],
    );
  }
}
