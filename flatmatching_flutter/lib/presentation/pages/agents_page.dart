import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../widgets/app_icons.dart';
// import 'package:intl/intl.dart';

import '../../data/models/agent.dart';

class AgentsPage extends StatefulWidget {
  const AgentsPage({super.key});

  @override
  State<AgentsPage> createState() => _AgentsPageState();
}

class _AgentsPageState extends State<AgentsPage> {
  final SupabaseClient _supabase = Supabase.instance.client;
  List<Agent> _allAgents = [];
  List<Agent> _filteredAgents = [];
  // List<SubscriptionPlan> _plans = []; (unused)
  bool _isLoading = true;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _fetchAgents();
  }

  Future<void> _fetchAgents() async {
    setState(() => _isLoading = true);
    try {
      // 1. Fetch agents
      final agentsResponse = await _supabase.from('agents').select().order('created_at', ascending: false);
      
      // 2. Fetch plans
      final plansResponse = await _supabase.from('subscription_plans').select('id, name');
      // _plans = (plansResponse as List).map((json) => SubscriptionPlan.fromJson(json)).toList();

      // 3. Fetch subscriptions
      final subsResponse = await _supabase.from('subscriptions').select('''
        id,
        agent_id,
        status,
        billing_cycle,
        start_date,
        end_date,
        subscription_plans (
          name
        )
      ''').order('created_at', ascending: false);

      final subsList = subsResponse as List;

      // 4. Merge
      final agents = (agentsResponse as List).map((agentJson) {
        final sub = subsList.firstWhere(
          (s) => s['agent_id'] == agentJson['id'],
          orElse: () => null,
        );

        int? daysRemaining;
        if (sub != null && sub['end_date'] != null) {
          final endDate = DateTime.parse(sub['end_date']);
          final today = DateTime.now();
          daysRemaining = endDate.difference(today).inDays;
        }

        return Agent(
          id: agentJson['id'],
          name: agentJson['name'],
          email: agentJson['email'],
          phone: agentJson['phone'],
          status: agentJson['status'],
          createdAt: agentJson['created_at'],
          role: agentJson['role'],
          subscriptionId: sub?['id'],
          subscriptionStatus: sub?['status'],
          billingCycle: sub?['billing_cycle'],
          startDate: sub?['start_date'],
          endDate: sub?['end_date'],
          daysRemaining: daysRemaining,
          planName: sub?['subscription_plans']?['name'],
        );
      }).toList();

      setState(() {
        _allAgents = agents;
        _applyFilters();
        _isLoading = false;
      });
    } catch (e) {
      debugPrint("Error fetching agents: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to load agents: $e')));
        setState(() => _isLoading = false);
      }
    }
  }

  void _applyFilters() {
    setState(() {
      _filteredAgents = _allAgents.where((a) {
        final query = _searchQuery.toLowerCase();
        return a.name.toLowerCase().contains(query) ||
            a.email.toLowerCase().contains(query) ||
            (a.phone?.toLowerCase().contains(query) ?? false);
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: _isLoading 
          ? const Center(child: CircularProgressIndicator()) 
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(AppIcons.userCog, color: Colors.amber[600], size: 32),
                              const SizedBox(width: 12),
                              const Text('Agents Management', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
                            ],
                          ),
                          const Text('View and manage all agents and their subscriptions', style: TextStyle(color: Colors.grey, fontSize: 14)),
                        ],
                      ),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(color: Colors.amber[50], borderRadius: BorderRadius.circular(20)),
                            child: Text('ADMIN ONLY', style: TextStyle(color: Colors.amber[800], fontSize: 11, fontWeight: FontWeight.bold)),
                          ),
                          const SizedBox(width: 12),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.indigo[600],
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                            onPressed: () {},
                            icon: const Icon(AppIcons.plus, size: 18),
                            label: const Text('Add Agent', style: TextStyle(fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),

                  // Search Bar
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 450),
                    child: TextField(
                      onChanged: (val) {
                        _searchQuery = val;
                        _applyFilters();
                      },
                      decoration: InputDecoration(
                        hintText: 'Search by name, email, or phone...',
                        prefixIcon: const Icon(AppIcons.search, size: 18),
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade200),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade200),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Stats row
                  _buildStatsRow(),
                  const SizedBox(height: 32),

                  // Table or cards depending on width
                  LayoutBuilder(
                    builder: (context, constraints) {
                      if (constraints.maxWidth > 900) {
                        return _buildAgentsTable();
                      } else {
                        return _buildAgentsGrid();
                      }
                    },
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildStatsRow() {
    final activeCount = _allAgents.where((a) => a.status == 'active').length;
    final activeSubs = _allAgents.where((a) => a.subscriptionStatus == 'active').length;
    final inactive = _allAgents.where((a) => a.status != 'active').length;

    return Row(
      children: [
        Expanded(child: _buildStatCard('Total Agents', _allAgents.length.toString(), Colors.blueGrey)),
        const SizedBox(width: 16),
        Expanded(child: _buildStatCard('Active Agents', activeCount.toString(), Colors.green)),
        const SizedBox(width: 16),
        Expanded(child: _buildStatCard('Active Subs', activeSubs.toString(), Colors.blue)),
        const SizedBox(width: 16),
        Expanded(child: _buildStatCard('Inactive/Suspended', inactive.toString(), Colors.red)),
      ],
    );
  }

  Widget _buildStatCard(String title, String value, MaterialColor color) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade100),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(color: Colors.grey, fontSize: 13, fontWeight: FontWeight.w500)),
          const SizedBox(height: 8),
          Text(value, style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: color.shade700)),
        ],
      ),
    );
  }

  Widget _buildAgentsTable() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            color: Colors.grey[50],
            child: const Row(
              children: [
                Expanded(flex: 3, child: Text('AGENT', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey))),
                Expanded(flex: 2, child: Text('STATUS', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey))),
                Expanded(flex: 2, child: Text('PLAN', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey))),
                Expanded(flex: 2, child: Text('REMAINING', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey))),
                Expanded(flex: 1, child: Text('ACTIONS', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey))),
              ],
            ),
          ),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _filteredAgents.length,
            separatorBuilder: (context, index) => Divider(height: 1, color: Colors.grey[100]),
            itemBuilder: (context, index) {
              final a = _filteredAgents[index];
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                child: Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: Colors.amber[500],
                            child: Text(a.name.substring(0, 1).toUpperCase(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(a.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                                Text(a.email, style: const TextStyle(color: Colors.grey, fontSize: 13)),
                              ],
                            ),
                          )
                        ],
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: _buildStatusChip(a.status),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(a.planName ?? 'No Plan', style: const TextStyle(fontWeight: FontWeight.w500)),
                    ),
                    Expanded(
                      flex: 2,
                      child: _buildRemainingDays(a.daysRemaining),
                    ),
                    Expanded(
                      flex: 1,
                      child: Row(
                        children: [
                          IconButton(icon: const Icon(AppIcons.pencil, size: 18, color: Colors.indigo), onPressed: () {}),
                          IconButton(icon: const Icon(AppIcons.trash2, size: 18, color: Colors.red), onPressed: () {}),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          )
        ],
      ),
    );
  }

  Widget _buildAgentsGrid() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 1,
        mainAxisExtent: 180,
        mainAxisSpacing: 16,
      ),
      itemCount: _filteredAgents.length,
      itemBuilder: (context, index) {
        final a = _filteredAgents[index];
        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Column(
            children: [
              Row(
                children: [
                   CircleAvatar(
                      backgroundColor: Colors.amber[500],
                      child: Text(a.name.substring(0, 1).toUpperCase(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    ),
                    const SizedBox(width: 12),
                     Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(a.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                            Text(a.email, style: const TextStyle(color: Colors.grey, fontSize: 12)),
                          ],
                        ),
                      ),
                      _buildStatusChip(a.status),
                ],
              ),
              const Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('PLAN', style: TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.bold)),
                      Text(a.planName ?? 'No Plan', style: const TextStyle(fontWeight: FontWeight.bold)),
                    ],
                  ),
                   Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('REMAINING', style: TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.bold)),
                      _buildRemainingDays(a.daysRemaining),
                    ],
                  )
                ],
              ),
              const Divider(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                   TextButton.icon(onPressed: (){}, icon: const Icon(AppIcons.pencil, size: 16), label: const Text('Edit')),
                   const SizedBox(width: 8),
                   TextButton.icon(onPressed: (){}, icon: const Icon(AppIcons.trash2, size: 16, color: Colors.red), label: const Text('Delete', style: TextStyle(color: Colors.red))),
                ],
              )
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatusChip(String status) {
    Color color;
    switch (status) {
      case 'active': color = Colors.green; break;
      case 'suspended': color = Colors.red; break;
      default: color = Colors.grey;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
      child: Text(status.toUpperCase(), style: TextStyle(color: (color as MaterialColor).shade700, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }

  Widget _buildRemainingDays(int? days) {
    if (days == null) return const Text('N/A', style: TextStyle(color: Colors.grey));
    Color color = days > 30 ? Colors.green : (days > 7 ? Colors.amber : Colors.red);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
      child: Text('$days DAYS', style: TextStyle(color: (color as MaterialColor).shade700, fontSize: 11, fontWeight: FontWeight.bold)),
    );
  }
}
