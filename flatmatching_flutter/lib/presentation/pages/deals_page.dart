import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../widgets/app_icons.dart';
import 'package:intl/intl.dart';
import '../widgets/gst_invoice_service.dart';

class DealsPage extends StatefulWidget {
  const DealsPage({super.key});

  @override
  State<DealsPage> createState() => _DealsPageState();
}

class _DealsPageState extends State<DealsPage> {
  final SupabaseClient _supabase = Supabase.instance.client;
  List<Map<String, dynamic>> _deals = [];
  bool _isLoading = true;
  String _searchTerm = '';
  Map<String, dynamic>? _agentGst;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return;
      final agentId = user.userMetadata?['agent_id'] ?? user.id;

      // Fetch Deals
      final dealsResponse = await _supabase
          .from('deal_closures')
          .select()
          .eq('agent_id', agentId)
          .order('deal_closed_date', ascending: false);
      
      // Fetch GST info
      final agentResponse = await _supabase
          .from('agents')
          .select('metadata')
          .eq('id', agentId)
          .single();

      setState(() {
        _deals = List<Map<String, dynamic>>.from(dealsResponse);
        _agentGst = agentResponse['metadata']?['gst_details'];
        _isLoading = false;
      });
    } catch (e) {
      debugPrint("Error loading deals: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load deals: $e'), backgroundColor: Colors.red),
        );
        setState(() => _isLoading = false);
      }
    }
  }

  List<Map<String, dynamic>> get _filteredDeals {
    if (_searchTerm.isEmpty) return _deals;
    return _deals.where((deal) {
      final location = (deal['location'] ?? '').toString().toLowerCase();
      final bhk = (deal['bhk_type'] ?? '').toString().toLowerCase();
      final search = _searchTerm.toLowerCase();
      return location.contains(search) || bhk.contains(search);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat.currency(symbol: '₹', decimalDigits: 0, locale: 'en_IN');

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Closed Deals', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
                const Text('History of your successful transactions', style: TextStyle(color: Colors.grey, fontSize: 14)),
                const SizedBox(height: 24),
                TextField(
                  onChanged: (val) => setState(() => _searchTerm = val),
                  decoration: InputDecoration(
                    hintText: 'Search location, BHK...',
                    prefixIcon: const Icon(AppIcons.search, size: 20),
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
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredDeals.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(AppIcons.fileText, size: 64, color: Colors.grey[300]),
                            const SizedBox(height: 16),
                            const Text('No closed deals found', style: TextStyle(color: Colors.grey, fontSize: 16, fontWeight: FontWeight.w500)),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        itemCount: _filteredDeals.length,
                        itemBuilder: (context, index) {
                          final deal = _filteredDeals[index];
                          final date = DateTime.parse(deal['deal_closed_date']);
                          final amount = (deal['rent_amount'] as num).toDouble();

                          return Container(
                            margin: const EdgeInsets.only(bottom: 16),
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 4)),
                              ],
                            ),
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(color: Colors.indigo[50], borderRadius: BorderRadius.circular(12)),
                                      child: Icon(AppIcons.fileText, color: Colors.indigo[600]),
                                    ),
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      children: [
                                        const Text('CLOSED VALUE', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey)),
                                        Text(currencyFormat.format(amount), style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Colors.indigo[600])),
                                      ],
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(deal['bhk_type'] ?? 'Property', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                                          const SizedBox(height: 8),
                                          Row(
                                            children: [
                                              const Icon(AppIcons.mapPin, size: 14, color: Colors.grey),
                                              const SizedBox(width: 4),
                                              Expanded(child: Text(deal['location'] ?? 'Unknown', style: const TextStyle(color: Colors.grey, fontSize: 13), overflow: TextOverflow.ellipsis)),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Row(
                                            children: [
                                              const Icon(AppIcons.calendar, size: 14, color: Colors.grey),
                                              const SizedBox(width: 4),
                                              Text(DateFormat('dd MMMM yyyy').format(date), style: const TextStyle(color: Colors.grey, fontSize: 13)),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    ElevatedButton.icon(
                                      onPressed: () {
                                        if (_agentGst == null) {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            const SnackBar(content: Text('GST details not configured. Using defaults.')),
                                          );
                                        }
                                        GstInvoiceService.generateAndDisplayInvoice(
                                          agentGst: _agentGst ?? {
                                            'company_name': 'Your Agency',
                                            'company_address': 'Address',
                                            'gst_number': 'N/A',
                                            'state_code': 'N/A'
                                          },
                                          tenantName: deal['tenant_name'] ?? 'Tenant',
                                          propertyInfo: deal['property_info'] ?? deal['bhk_type'] ?? 'Property',
                                          amount: amount,
                                          date: date,
                                        );
                                      },
                                      icon: const Icon(AppIcons.fileText, size: 16),
                                      label: const Text('Invoice'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.indigo[600],
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(horizontal: 16),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
