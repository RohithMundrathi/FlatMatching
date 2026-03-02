import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../widgets/app_icons.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:go_router/go_router.dart';
// import 'matching_page.dart'; (unused since we use go_router path)

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final SupabaseClient _supabase = Supabase.instance.client;
  List<Map<String, dynamic>> _matches = [];
  Map<String, int> _stats = {'high': 0, 'medium': 0, 'total': 0, 'average': 0};
  bool _isLoading = true;
  bool _isGenerating = false;
  String _activeFilter = 'high';
  int _visibleCount = 6;

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    setState(() => _isLoading = true);
    try {
      final response = await _supabase
          .from('vw_tenant_matches_detailed')
          .select('tenant_id, tenant_name, tenant_phone, flat_id, flat_no, flat_location, flat_rent, match_score, match_color, community_name')
          .order('match_score', ascending: false)
          .limit(200);

      final transformed = (response as List).map((row) => {
            'id': '${row['tenant_id']}-${row['flat_id']}',
            'tenant_name': row['tenant_name'] ?? 'Unknown',
            'tenant_phone': row['tenant_phone'],
            'flat_name': row['flat_no'] ?? 'Unknown',
            'flat_location': row['flat_location'] ?? 'Unknown',
            'flat_rent': row['flat_rent'],
            'match_score': row['match_score'],
            'match_percentage': (row['match_score'] as num).round(),
            'match_color': row['match_score'] >= 90 ? 'green' : row['match_score'] >= 70 ? 'blue' : 'orange',
            'community_name': row['community_name'],
          }).toList();

      final highCount = transformed.where((m) => m['match_percentage'] >= 70).length;
      final mediumCount = transformed.where((m) => m['match_percentage'] >= 50 && m['match_percentage'] < 70).length;
      final avg = transformed.isEmpty ? 0 : (transformed.fold<int>(0, (s, m) => s + (m['match_percentage'] as int)) / transformed.length).round();

      setState(() {
        _matches = transformed;
        _stats = {
          'high': highCount,
          'medium': mediumCount,
          'total': transformed.length,
          'average': avg,
        };
        _isLoading = false;
      });
    } catch (e) {
      debugPrint("Error fetching data: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _generateMatches() async {
    setState(() => _isGenerating = true);
    try {
      await _supabase.rpc('generate_all_matches');
      await _fetchData();
    } catch (e) {
      debugPrint("Generation error: $e");
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Generation failed: $e')));
    } finally {
      if (mounted) setState(() => _isGenerating = false);
    }
  }

  List<Map<String, dynamic>> get _filteredMatches {
    return _matches.where((m) {
      final score = m['match_percentage'] as int;
      if (_activeFilter == 'high') return score >= 70;
      return score >= 50 && score < 70;
    }).toList();
  }

  Color _getBadgeColor(int score) {
    if (score >= 90) return Colors.teal;
    if (score >= 70) return Colors.blue;
    return Colors.amber;
  }

  void _showMatchDetails(Map<String, dynamic> match) {
    // For now we'll just navigate to the matching page or show a bottom sheet
    // To keep it simple and consistent, let's use a bottom sheet like on the Matching page
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _DashboardMatchDetailSheet(match: match),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final filtered = _filteredMatches;
    final visibleList = filtered.take(_visibleCount).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth < 600) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Dashboard Overview', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    _buildGenerateButton(),
                  ],
                );
              }
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Dashboard Overview', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
                  _buildGenerateButton(),
                ],
              );
            }
          ),
          const SizedBox(height: 24),

          // Stats Cards
          GridView.count(
            crossAxisCount: MediaQuery.of(context).size.width > 1200 ? 4 : (MediaQuery.of(context).size.width > 800 ? 2 : 1),
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: 2.5,
            children: [
              _buildStatCard('High Matches', 'Strong strength', _stats['high'].toString(), AppIcons.sparkles, Colors.indigo),
              _buildStatCard('Medium Matches', 'Moderate strength', _stats['medium'].toString(), AppIcons.zap, Colors.amber),
              _buildStatCard('Total Matches', 'All matches', _stats['total'].toString(), AppIcons.layers, Colors.blueGrey),
              _buildStatCard('Avg Score', 'Score', '${_stats['average']}%', AppIcons.activity, Colors.teal),
            ],
          ),

          const SizedBox(height: 32),

          // Filters
          Row(
            children: [
              _buildFilterBtn('high', '70 - 100% Match', _stats['high']!),
              const SizedBox(width: 12),
              _buildFilterBtn('medium', '50 - 70% Match', _stats['medium']!),
            ],
          ),

          const SizedBox(height: 24),

          // Matches Grid
          if (filtered.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 48),
              alignment: Alignment.center,
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade200)),
              child: Column(
                children: [
                  const Icon(AppIcons.users, size: 64, color: Colors.grey),
                  const SizedBox(height: 16),
                  const Text('No Matches Found', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  const Text('Generate matches to see results here', style: TextStyle(color: Colors.grey)),
                  const SizedBox(height: 24),
                  _buildGenerateButton(),
                ],
              ),
            )
          else ...[
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: MediaQuery.of(context).size.width > 1200 ? 3 : (MediaQuery.of(context).size.width > 800 ? 2 : 1),
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                mainAxisExtent: 180,
              ),
              itemCount: visibleList.length,
              itemBuilder: (context, i) {
                final match = visibleList[i];
                final score = match['match_percentage'] as int;
                final bColor = _getBadgeColor(score);

                return InkWell(
                  onTap: () => _showMatchDetails(match),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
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
                                Text(match['tenant_name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                const Text('Tenant', style: TextStyle(fontSize: 12, color: Colors.grey)),
                              ],
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(color: bColor, borderRadius: BorderRadius.circular(16)),
                              child: Text('$score%', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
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
                            Text(match['flat_name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                const Icon(AppIcons.building, size: 14, color: Colors.grey),
                                const SizedBox(width: 4),
                                Text(match['flat_location'], style: const TextStyle(color: Colors.grey, fontSize: 13)),
                              ],
                            )
                          ],
                        ),
                      ),
                      const Spacer(),
                      LinearProgressIndicator(
                        value: score / 100,
                        backgroundColor: Colors.grey.shade100,
                        color: bColor,
                        minHeight: 6,
                      ),
                    ],
                  ),
                ),
              );
              },
            ),
            if (_visibleCount < filtered.length) ...[
              const SizedBox(height: 24),
              Center(
                child: OutlinedButton.icon(
                  onPressed: () => context.go('/matching'),
                  icon: const Icon(AppIcons.sparkles, size: 16),
                  label: const Text('View All Matches'),
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12)
                  ),
                ),
              )
            ]
          ]
        ],
      ),
    );
  }

  Widget _buildFilterBtn(String id, String label, int count) {
    final active = _activeFilter == id;
    return InkWell(
      onTap: () {
        setState(() {
          _activeFilter = id;
          _visibleCount = 6;
        });
      },
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          color: active ? Colors.indigo[600] : Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: active ? Colors.indigo[600]! : Colors.grey.shade300),
          boxShadow: active ? [BoxShadow(color: Colors.indigo.withValues(alpha: 0.3), blurRadius: 8, offset: const Offset(0, 4))] : [],
        ),
        child: Row(
          children: [
            Text(label, style: TextStyle(color: active ? Colors.white : Colors.black87, fontWeight: FontWeight.bold)),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: active ? Colors.white.withValues(alpha: 0.2) : Colors.grey.shade100,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text('$count', style: TextStyle(color: active ? Colors.white : Colors.black87, fontSize: 12, fontWeight: FontWeight.bold)),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildGenerateButton() {
    return ElevatedButton.icon(
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.indigo[600],
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      onPressed: _isGenerating ? null : _generateMatches,
      icon: _isGenerating ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Icon(AppIcons.refreshCw, size: 18),
      label: Text(_isGenerating ? 'Generating...' : 'Generate Matches', style: const TextStyle(fontWeight: FontWeight.bold)),
    );
  }

  Widget _buildStatCard(String title, String subtitle, String value, IconData icon, MaterialColor color) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 4, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: Colors.black87)),
                  Text(subtitle, style: const TextStyle(fontSize: 11, color: Colors.grey)),
                ],
              ),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: color.shade50, borderRadius: BorderRadius.circular(8)),
                child: Icon(icon, color: color.shade600, size: 20),
              )
            ],
          ),
          Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

class _DashboardMatchDetailSheet extends StatelessWidget {
  final Map<String, dynamic> match;
  const _DashboardMatchDetailSheet({required this.match});

  Color _getScoreColor(num score) {
    if (score >= 90) return const Color(0xFF10B981);
    if (score >= 80) return Colors.blue;
    if (score >= 70) return Colors.amber;
    return Colors.blueGrey;
  }

  @override
  Widget build(BuildContext context) {
    final score = match['match_percentage'] as int;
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
          Container(
            width: 80, height: 80,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: Text('$score%', style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(height: 24),
          _buildInfoRow(AppIcons.users, 'TENANT', match['tenant_name']),
          if (match['tenant_phone'] != null)
             _buildInfoRow(AppIcons.phone, 'PHONE', match['tenant_phone']),
          _buildInfoRow(AppIcons.building, 'PROPERTY', match['community_name'] ?? match['flat_name']),
          _buildInfoRow(AppIcons.mapPin, 'LOCATION', match['flat_location']),
          _buildInfoRow(AppIcons.indianRupee, 'RENT', currencyFormat.format(match['flat_rent'] ?? 0)),
          const SizedBox(height: 32),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    final phone = match['tenant_phone'];
                    if (phone != null) launchUrl(Uri.parse('tel:$phone'));
                  },
                  icon: const Icon(AppIcons.phone, size: 18),
                  label: const Text('Call'),
                  style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(AppIcons.externalLink, size: 18),
                  label: const Text('Details'),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.indigo[600], foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                ),
              ),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 16, color: Colors.grey),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.bold)),
              Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            ],
          )
        ],
      ),
    );
  }
}
