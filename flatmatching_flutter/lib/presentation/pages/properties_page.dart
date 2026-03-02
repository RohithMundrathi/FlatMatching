import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../widgets/app_icons.dart';
import 'package:intl/intl.dart';
import '../widgets/deal_closure_sheet.dart';

import '../../data/models/property.dart';

class PropertiesPage extends StatefulWidget {
  const PropertiesPage({super.key});

  @override
  State<PropertiesPage> createState() => _PropertiesPageState();
}

class _PropertiesPageState extends State<PropertiesPage> {
  final SupabaseClient _supabase = Supabase.instance.client;
  List<Property> _allProperties = [];
  List<Property> _filteredProperties = [];
  bool _isLoading = true;
  String _searchTerm = '';
  bool _showFilters = false;
  
  // Filter states
  String _filterBhk = '';
  String _filterFurnishing = '';
  String _filterFacing = '';
  String _filterAvailability = '';

  final _currencyFormat = NumberFormat.currency(symbol: '₹', decimalDigits: 0, locale: 'en_IN');

  @override
  void initState() {
    super.initState();
    _loadProperties();
  }

  Future<void> _loadProperties() async {
    setState(() => _isLoading = true);
    try {
      final response = await _supabase.from('flats').select().order('created_at', ascending: false);
      final properties = (response as List).map((json) => Property.fromJson(json)).toList();
      setState(() {
        _allProperties = properties;
        _applyFilters();
        _isLoading = false;
      });
    } catch (e) {
      debugPrint("Error loading properties: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to load properties: $e')));
        setState(() => _isLoading = false);
      }
    }
  }

  void _applyFilters() {
    setState(() {
      _filteredProperties = _allProperties.where((p) {
        if (_searchTerm.isNotEmpty) {
          final search = _searchTerm.toLowerCase();
          final matchesText = p.flatNo.toLowerCase().contains(search) ||
              p.location.toLowerCase().contains(search) ||
              p.communityName.toLowerCase().contains(search);
          if (!matchesText) return false;
        }

        if (_filterBhk.isNotEmpty && p.bhkType.toString() != _filterBhk) return false;
        if (_filterFurnishing.isNotEmpty && p.furnishingType != _filterFurnishing) return false;
        if (_filterFacing.isNotEmpty && p.facing != _filterFacing) return false;
        if (_filterAvailability.isNotEmpty) {
          final isAvailable = _filterAvailability == 'true';
          if (p.available != isAvailable) return false;
        }

        return true;
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Properties', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
                  Text('Manage and track all your property listings', style: TextStyle(color: Colors.grey, fontSize: 14)),
                ],
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.indigo[600],
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                onPressed: () {},
                icon: const Icon(AppIcons.plus, size: 18),
                label: const Text('Add Property', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Search and Filter Bar
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        onChanged: (val) {
                          _searchTerm = val;
                          _applyFilters();
                        },
                        decoration: InputDecoration(
                          hintText: 'Search flat, location, community...',
                          prefixIcon: const Icon(AppIcons.search, size: 18),
                          filled: true,
                          fillColor: Colors.grey.shade50,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(color: Colors.grey.shade200),
                          ),
                          contentPadding: const EdgeInsets.symmetric(vertical: 0),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    OutlinedButton.icon(
                      onPressed: () => setState(() => _showFilters = !_showFilters),
                      icon: const Icon(AppIcons.filter, size: 18),
                      label: const Text('Filters'),
                      style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      ),
                    ),
                  ],
                ),
                if (_showFilters) ...[
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      _buildFilterDropdown('BHK', ['1', '2', '3', '4'], _filterBhk, (val) {
                        setState(() => _filterBhk = val ?? '');
                        _applyFilters();
                      }),
                      _buildFilterDropdown('Furnishing', ['fully', 'semi', 'unfurnished'], _filterFurnishing, (val) {
                        setState(() => _filterFurnishing = val ?? '');
                        _applyFilters();
                      }),
                      _buildFilterDropdown('Facing', ['N', 'S', 'E', 'W', 'NE', 'NW', 'SE', 'SW'], _filterFacing, (val) {
                        setState(() => _filterFacing = val ?? '');
                        _applyFilters();
                      }),
                      _buildFilterDropdown('Availability', ['true', 'false'], _filterAvailability, (val) {
                        setState(() => _filterAvailability = val ?? '');
                        _applyFilters();
                      }),
                    ],
                  )
                ]
              ],
            ),
          ),

          const SizedBox(height: 24),

          if (_isLoading)
            const Center(child: Padding(padding: EdgeInsets.all(48.0), child: CircularProgressIndicator()))
          else if (_filteredProperties.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(48.0),
                child: Column(
                  children: [
                    const Icon(AppIcons.building, size: 64, color: Colors.grey),
                    const SizedBox(height: 16),
                    const Text('No properties found', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const Text('Try adjusting your search or filters', style: TextStyle(color: Colors.grey)),
                  ],
                ),
              ),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: MediaQuery.of(context).size.width > 1200 ? 3 : (MediaQuery.of(context).size.width > 800 ? 2 : 1),
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                mainAxisExtent: 260,
              ),
              itemCount: _filteredProperties.length,
              itemBuilder: (context, index) {
                final p = _filteredProperties[index];
                return _buildPropertyCard(p);
              },
            ),
        ],
      ),
    );
  }

  Widget _buildFilterDropdown(String label, List<String> options, String currentVal, Function(String?) onChange) {
    return SizedBox(
      width: 150,
      child: DropdownButtonFormField<String>(
        initialValue: currentVal.isEmpty ? null : currentVal,
        decoration: InputDecoration(
          labelText: label,
          hintText: 'All',
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        ),
        items: [
          const DropdownMenuItem(value: null, child: Text('All')),
          ...options.map((opt) => DropdownMenuItem(value: opt, child: Text(opt.toUpperCase()))),
        ],
        onChanged: onChange,
      ),
    );
  }

  Widget _buildPropertyCard(Property p) {
    return Container(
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40, height: 40,
                  decoration: BoxDecoration(
                    color: p.available ? Colors.green[50] : Colors.grey[100],
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(AppIcons.building, color: p.available ? Colors.green[600] : Colors.grey[400], size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('S.NO: ${p.sNo ?? '-'}', style: TextStyle(fontSize: 10, color: Colors.grey.shade500, fontWeight: FontWeight.bold)),
                      Text(p.flatNo, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      Text('${p.bhkType} BHK', style: const TextStyle(fontSize: 13, color: Colors.grey)),
                    ],
                  ),
                ),
                PopupMenuButton(
                  icon: const Icon(AppIcons.moreHorizontal, size: 20, color: Colors.grey),
                  itemBuilder: (context) => [
                    const PopupMenuItem(value: 'edit', child: Text('Edit')),
                    const PopupMenuItem(value: 'deal', child: Text('Mark Deal Status')),
                    const PopupMenuItem(value: 'delete', child: Text('Delete', style: TextStyle(color: Colors.red))),
                  ],
                  onSelected: (val) {
                    if (val == 'deal') {
                      showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                        builder: (context) => DealClosureBottomSheet(
                          item: p.toJson(),
                          itemType: 'property',
                          onSuccess: _loadProperties,
                        ),
                      );
                    }
                  },
                )
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                Row(
                  children: [
                    const Icon(AppIcons.mapPin, size: 14, color: Colors.grey),
                    const SizedBox(width: 6),
                    Expanded(child: Text(p.location.isEmpty ? p.communityName : p.location, style: const TextStyle(fontSize: 13, color: Colors.black87), overflow: TextOverflow.ellipsis)),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _buildFeatureInfo('Rent', _currencyFormat.format(p.rent)),
                    const SizedBox(width: 12),
                    _buildFeatureInfo('Size', '${p.sft} sqft'),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    if (p.facing.isNotEmpty)
                      _buildTag(p.facing, Colors.blue),
                    const SizedBox(width: 8),
                    if (p.furnishingType.isNotEmpty)
                      _buildTag(p.furnishingType, Colors.purple),
                  ],
                )
              ],
            ),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              border: Border(top: BorderSide(color: Colors.grey.shade100)),
              borderRadius: const BorderRadius.only(bottomLeft: Radius.circular(12), bottomRight: Radius.circular(12)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: p.available ? Colors.green[100] : Colors.grey[200],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(p.available ? 'Available' : 'Occupied', style: TextStyle(color: p.available ? Colors.green[700] : Colors.grey[600], fontSize: 11, fontWeight: FontWeight.bold)),
                ),
                TextButton.icon(
                  onPressed: () {},
                  icon: const Icon(AppIcons.chevronDown, size: 14),
                  label: const Text('View Matches', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                  style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: Size.zero, tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                )
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildFeatureInfo(String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(8)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey)),
            Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Widget _buildTag(String text, MaterialColor color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: color.shade50, borderRadius: BorderRadius.circular(12)),
      child: Text(text.replaceAll('_', ' ').toUpperCase(), style: TextStyle(color: color.shade700, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }
}
