import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../widgets/app_icons.dart';
import '../widgets/deal_closure_sheet.dart';
// import 'package:intl/intl.dart';

import '../../data/models/lead.dart';

class LeadsPage extends StatefulWidget {
  const LeadsPage({super.key});

  @override
  State<LeadsPage> createState() => _LeadsPageState();
}

class _LeadsPageState extends State<LeadsPage> {
  final SupabaseClient _supabase = Supabase.instance.client;
  List<Lead> _allLeads = [];
  List<Lead> _filteredLeads = [];
  bool _isLoading = true;
  String _searchTerm = '';
  String _viewMode = 'kanban'; // 'list' or 'kanban'
  
  final List<Map<String, dynamic>> _kanbanStages = [
    {'id': 'new_lead', 'label': 'New Lead', 'color': Colors.blue},
    {'id': 'contacted', 'label': 'Contacted', 'color': Colors.purple},
    {'id': 'needs_analysis', 'label': 'Needs Analysis', 'color': Colors.indigo},
    {'id': 'viewings_scheduled', 'label': 'Viewings Scheduled', 'color': Colors.pink},
    {'id': 'offer_made', 'label': 'Offer Made', 'color': Colors.amber},
    {'id': 'negotiation', 'label': 'Negotiation', 'color': Colors.orange},
    {'id': 'under_contract', 'label': 'Under Contract', 'color': Colors.green},
    {'id': 'commission_paid', 'label': 'Commission Paid', 'color': Colors.green},
  ];

  @override
  void initState() {
    super.initState();
    _loadLeads();
  }

  Future<void> _loadLeads() async {
    setState(() => _isLoading = true);
    try {
      final response = await _supabase.from('tenants').select().order('created_at', ascending: false);
      final leads = (response as List).map((json) => Lead.fromJson(json)).toList();
      setState(() {
        _allLeads = leads;
        _applyFilters();
        _isLoading = false;
      });
    } catch (e) {
      debugPrint("Error loading leads: $e");
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _applyFilters() {
    setState(() {
      _filteredLeads = _allLeads.where((l) {
        if (_searchTerm.isNotEmpty) {
          final search = _searchTerm.toLowerCase();
          return l.name.toLowerCase().contains(search) ||
              (l.phone?.contains(search) ?? false);
        }
        return true;
      }).toList();
    });
  }

  String _normalizeStatus(String? status) {
    if (status == null || status == 'active' || status == 'new') return 'new_lead';
    if (status == 'converted') return 'commission_paid';
    return status;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(24.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Leads', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
                    Text('Manage and track all your tenant leads', style: TextStyle(color: Colors.grey, fontSize: 14)),
                  ],
                ),
                Row(
                  children: [
                    SizedBox(
                      width: 250,
                      child: TextField(
                        onChanged: (val) {
                          _searchTerm = val;
                          _applyFilters();
                        },
                        decoration: InputDecoration(
                          hintText: 'Search leads...',
                          prefixIcon: const Icon(AppIcons.search, size: 16),
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey.shade200)),
                          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey.shade200)),
                          contentPadding: const EdgeInsets.symmetric(vertical: 0),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(color: Colors.white, border: Border.all(color: Colors.grey.shade200), borderRadius: BorderRadius.circular(8)),
                      child: Row(
                        children: [
                          IconButton(
                            icon: Icon(AppIcons.list, color: _viewMode == 'list' ? Colors.indigo : Colors.grey, size: 20),
                            onPressed: () => setState(() => _viewMode = 'list'),
                          ),
                          IconButton(
                            icon: Icon(AppIcons.layoutGrid, color: _viewMode == 'kanban' ? Colors.indigo : Colors.grey, size: 20),
                            onPressed: () => setState(() => _viewMode = 'kanban'),
                          ),
                        ],
                      ),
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
                      label: const Text('Add Lead', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ],
            ),
          ),

          if (_viewMode == 'kanban')
            Expanded(child: _buildKanbanView())
          else
            Expanded(child: _buildListView()),
        ],
      ),
    );
  }

  Widget _buildKanbanView() {
    return ListView.builder(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      itemCount: _kanbanStages.length,
      itemBuilder: (context, index) {
        final stage = _kanbanStages[index];
        final stageLeads = _filteredLeads.where((l) => _normalizeStatus(l.status) == stage['id']).toList();
        
        return Container(
          width: 300,
          margin: const EdgeInsets.only(right: 16, bottom: 24),
          decoration: BoxDecoration(
            color: Colors.grey.shade100.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.5),
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                  border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(width: 8, height: 8, decoration: BoxDecoration(color: stage['color'], shape: BoxShape.circle)),
                        const SizedBox(width: 8),
                        Text(stage['label'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade200)),
                      child: Text('${stageLeads.length}', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                    )
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: stageLeads.length,
                  itemBuilder: (context, idx) {
                    final lead = stageLeads[idx];
                    return _buildKanbanCard(lead);
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildKanbanCard(Lead lead) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 4, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(lead.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          Text(lead.occupation ?? 'No occupation', style: const TextStyle(fontSize: 11, color: Colors.grey)),
          const SizedBox(height: 12),
          Row(
            children: [
              _buildMiniTag('${lead.bhkType} BHK', Colors.indigo),
              const SizedBox(width: 6),
              _buildMiniTag('₹${(lead.budgetMax/1000).round()}K Max', Colors.green),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(AppIcons.clock, size: 12, color: Colors.grey),
                  SizedBox(width: 4),
                  Text('3d ago', style: TextStyle(fontSize: 10, color: Colors.grey)),
                ],
              ),
              const Icon(AppIcons.moreHorizontal, size: 16, color: Colors.grey),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildListView() {
    return GridView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: MediaQuery.of(context).size.width > 1200 ? 3 : (MediaQuery.of(context).size.width > 800 ? 2 : 1),
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        mainAxisExtent: 220,
      ),
      itemCount: _filteredLeads.length,
      itemBuilder: (context, index) {
        final lead = _filteredLeads[index];
        return _buildLeadListCard(lead);
      },
    );
  }

  Widget _buildLeadListCard(Lead lead) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                CircleAvatar(backgroundColor: Colors.indigo, child: Text(lead.name[0].toUpperCase(), style: const TextStyle(color: Colors.white))),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('S.NO: ${lead.sNo ?? '-'}', style: const TextStyle(fontSize: 10, color: Colors.grey)),
                      Text(lead.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                      Text(lead.occupation ?? 'Not specified', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                    ],
                  ),
                ),
                PopupMenuButton(
                  icon: const Icon(AppIcons.moreHorizontal, size: 18),
                  itemBuilder: (context) => [
                    const PopupMenuItem(value: 'edit', child: Text('Edit')),
                    const PopupMenuItem(value: 'deal', child: Text('Mark Deal Status')),
                    const PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                  onSelected: (val) {
                    if (val == 'deal') {
                      showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                        builder: (context) => DealClosureBottomSheet(
                          item: lead.toJson(),
                          itemType: 'tenant',
                          onSuccess: _loadLeads,
                        ),
                      );
                    }
                  },
                )
              ],
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Icon(AppIcons.smartphone, size: 14, color: Colors.grey),
                const SizedBox(width: 8),
                Text(lead.phone ?? 'No phone', style: const TextStyle(fontSize: 13)),
              ],
            ),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: const BorderRadius.vertical(bottom: Radius.circular(12))),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                 _buildMiniTag(lead.status ?? 'ACTIVE', Colors.green),
                 TextButton.icon(onPressed: (){}, icon: const Icon(AppIcons.chevronDown, size: 14), label: const Text('View Matches', style: TextStyle(fontSize: 11)))
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildMiniTag(String text, MaterialColor color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: color.shade50, borderRadius: BorderRadius.circular(12)),
      child: Text(text.toUpperCase(), style: TextStyle(color: color.shade700, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }
}
