import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../widgets/app_icons.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

class MatchingPage extends StatefulWidget {
  const MatchingPage({super.key});

  @override
  State<MatchingPage> createState() => _MatchingPageState();
}

class _MatchingPageState extends State<MatchingPage> {
  final SupabaseClient _supabase = Supabase.instance.client;
  List<Map<String, dynamic>> _matches = [];
  bool _isLoading = true;
  bool _isGenerating = false;
  String _activeFilter = 'high'; // 'high' (>=70) or 'medium' (50-70)

  @override
  void initState() {
    super.initState();
    _fetchMatches();
  }

  Future<void> _fetchMatches() async {
    setState(() => _isLoading = true);
    try {
      final response = await _supabase
          .from('vw_tenant_matches_detailed')
          .select('tenant_id, tenant_name, tenant_phone, flat_id, flat_no, flat_location, flat_rent, match_score, match_color, community_name')
          .order('match_score', ascending: false)
          .limit(200);

      setState(() {
        _matches = List<Map<String, dynamic>>.from(response);
        _isLoading = false;
      });
    } catch (e) {
      debugPrint("Error fetching matches: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _generateMatches() async {
    setState(() => _isGenerating = true);
    try {
      final res = await _supabase.rpc('generate_all_matches');
      final count = (res as List).isNotEmpty ? res[0]['total_matches_created'] : 0;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Generated $count matches!')));
      }
      await _fetchMatches();
    } catch (e) {
      debugPrint("Generation error: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to generate: $e')));
      }
    } finally {
      if (mounted) setState(() => _isGenerating = false);
    }
  }

  List<Map<String, dynamic>> get _filteredMatches {
    return _matches.where((m) {
      final score = (m['match_score'] as num).round();
      if (_activeFilter == 'high') return score >= 70;
      if (_activeFilter == 'medium') return score >= 50 && score < 70;
      return true;
    }).toList();
  }

  Map<String, int> get _stats {
    return {
      'high': _matches.where((m) => (m['match_score'] as num) >= 70).length,
      'medium': _matches.where((m) => (m['match_score'] as num) >= 50 && (m['match_score'] as num) < 70).length,
    };
  }

  Color _getScoreColor(num score) {
    if (score >= 90) return const Color(0xFF10B981);
    if (score >= 80) return Colors.blue;
    if (score >= 70) return Colors.amber;
    return Colors.blueGrey;
  }

  void _showMatchDetails(Map<String, dynamic> match) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _MatchDetailSheet(match: match),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredMatches;
    final stats = _stats;

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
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
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('AI Matching', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
                          Text('Find perfect tenant-property matches', style: TextStyle(color: Colors.grey, fontSize: 14)),
                        ],
                      ),
                      ElevatedButton.icon(
                        onPressed: _isGenerating ? null : _generateMatches,
                        icon: _isGenerating 
                            ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : const Icon(AppIcons.refreshCw, size: 18),
                        label: Text(_isGenerating ? 'Generating...' : 'Generate Matches'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.indigo[600],
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),

                  // Filter Tabs
                  Row(
                    children: [
                      _buildFilterBtn('high', '70 - 100% Match', stats['high']!, Colors.purple),
                      const SizedBox(width: 12),
                      _buildFilterBtn('medium', '50 - 70% Match', stats['medium']!, Colors.purple),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Matches Grid
                  if (filtered.isEmpty)
                    _buildEmptyState()
                  else
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: MediaQuery.of(context).size.width > 1200 ? 3 : (MediaQuery.of(context).size.width > 800 ? 2 : 1),
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                        mainAxisExtent: 180,
                      ),
                      itemCount: filtered.length,
                      itemBuilder: (context, i) {
                        final m = filtered[i];
                        final score = (m['match_score'] as num).round();
                        final color = _getScoreColor(score);

                        return InkWell(
                          onTap: () => _showMatchDetails(m),
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: Colors.grey.shade200),
                              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 10, offset: const Offset(0, 4))],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(m['tenant_name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                          const Text('Tenant', style: TextStyle(fontSize: 12, color: Colors.grey)),
                                        ],
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(16)),
                                        child: Text('$score%', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                                      )
                                    ],
                                  ),
                                ),
                                const Divider(height: 1),
                                Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(m['community_name'] ?? m['flat_no'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16), maxLines: 1, overflow: TextOverflow.ellipsis),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          const Icon(AppIcons.mapPin, size: 14, color: Colors.grey),
                                          const SizedBox(width: 4),
                                          Expanded(child: Text(m['flat_location'], style: const TextStyle(color: Colors.grey, fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis)),
                                        ],
                                      )
                                    ],
                                  ),
                                ),
                                const Spacer(),
                                LinearProgressIndicator(
                                  value: score / 100,
                                  backgroundColor: Colors.grey.shade100,
                                  color: color,
                                  minHeight: 6,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
    );
  }

  Widget _buildFilterBtn(String id, String label, int count, Color activeColor) {
    final active = _activeFilter == id;
    return InkWell(
      onTap: () => setState(() => _activeFilter = id),
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          color: active ? activeColor : Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: active ? activeColor : Colors.grey.shade300),
          boxShadow: active ? [BoxShadow(color: activeColor.withValues(alpha: 0.3), blurRadius: 8, offset: const Offset(0, 4))] : [],
        ),
        child: Row(
          children: [
            Text(label, style: TextStyle(color: active ? Colors.white : const Color(0xFF64748B), fontWeight: FontWeight.bold)),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: active ? Colors.white.withValues(alpha: 0.2) : Colors.grey.shade100,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text('$count', style: TextStyle(color: active ? Colors.white : const Color(0xFF1E293B), fontSize: 11, fontWeight: FontWeight.bold)),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 64),
      alignment: Alignment.center,
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade200)),
      child: Column(
        children: [
          const Icon(AppIcons.sparkles, size: 64, color: Colors.grey),
          const SizedBox(height: 16),
          const Text('No matches in this range', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          const Text('Try a different filter or generate more matches', style: TextStyle(color: Colors.grey)),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _generateMatches,
            icon: const Icon(AppIcons.refreshCw, size: 18),
            label: const Text('Generate Matches'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.indigo[600],
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
          ),
        ],
      ),
    );
  }
}

class _MatchDetailSheet extends StatelessWidget {
  final Map<String, dynamic> match;
  const _MatchDetailSheet({required this.match});

  Color _getScoreColor(num score) {
    if (score >= 90) return const Color(0xFF10B981);
    if (score >= 80) return Colors.blue;
    if (score >= 70) return Colors.amber;
    return Colors.blueGrey;
  }

  String _getScoreLabel(num score) {
    if (score >= 90) return 'Excellent Match';
    if (score >= 80) return 'Great Match';
    if (score >= 70) return 'Good Match';
    return 'Fair Match';
  }

  @override
  Widget build(BuildContext context) {
    final score = (match['match_score'] as num).round();
    final color = _getScoreColor(score);
    final currencyFormat = NumberFormat.currency(symbol: '₹', decimalDigits: 0, locale: 'en_IN');

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).padding.bottom + 24,
        left: 24, right: 24, top: 12,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 24),
          const Text('Match Details', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 32),

          // Score Indicator
          Container(
            width: 100, height: 100,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('$score%', style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(_getScoreLabel(score), style: TextStyle(color: Colors.grey[600], fontWeight: FontWeight.bold)),
          const SizedBox(height: 32),

          // Tenant Card
          _buildInfoSection(
            icon: AppIcons.users,
            label: 'TENANT',
            child: Row(
              children: [
                Container(
                  width: 48, height: 48,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Colors.indigo, Colors.purple]),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    match['tenant_name'].toString().split(' ').map((n) => n[0]).join('').toUpperCase().substring(0, 1),
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(match['tenant_name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                      if (match['tenant_phone'] != null)
                        Text(match['tenant_phone'], style: const TextStyle(color: Colors.indigo, fontWeight: FontWeight.w500)),
                    ],
                  ),
                )
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Property Card
          _buildInfoSection(
            icon: AppIcons.building,
            label: 'PROPERTY',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(match['community_name'] ?? match['flat_no'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                Row(
                  children: [
                    const Icon(AppIcons.mapPin, size: 14, color: Colors.grey),
                    const SizedBox(width: 4),
                    Text(match['flat_location'], style: const TextStyle(color: Colors.grey)),
                  ],
                ),
                const SizedBox(height: 12),
                Text(currencyFormat.format(match['flat_rent'] ?? 0), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.indigo)),
              ],
            ),
          ),
          const SizedBox(height: 32),

          // Actions
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    final phone = match['tenant_phone'];
                    if (phone != null) launchUrl(Uri.parse('tel:$phone'));
                  },
                  icon: const Icon(AppIcons.phone),
                  label: const Text('Contact Tenant'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    // Could navigate to property detail if implemented
                  },
                  icon: const Icon(AppIcons.externalLink),
                  label: const Text('View Property'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.indigo[600],
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildInfoSection({required IconData icon, required String label, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.grey[50], borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: Colors.grey),
              const SizedBox(width: 6),
              Text(label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 1.1)),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}
