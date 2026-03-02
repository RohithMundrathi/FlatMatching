import 'package:flutter/material.dart';
import 'app_icons.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'gst_invoice_service.dart';

class DealClosureBottomSheet extends StatefulWidget {
  final Map<String, dynamic> item;
  final String itemType; // 'property' or 'tenant'
  final VoidCallback onSuccess;

  const DealClosureBottomSheet({
    super.key,
    required this.item,
    required this.itemType,
    required this.onSuccess,
  });

  @override
  State<DealClosureBottomSheet> createState() => _DealClosureBottomSheetState();
}

class _DealClosureBottomSheetState extends State<DealClosureBottomSheet> {
  final SupabaseClient _supabase = Supabase.instance.client;
  bool _isClosed = true;
  DateTime _selectedDate = DateTime.now();
  late TextEditingController _amountController;
  bool _isSubmitting = false;
  bool _isSuccess = false;
  Map<String, dynamic>? _agentGst;

  @override
  void initState() {
    super.initState();
    final initialAmount = widget.item['rent'] ?? widget.item['budget_max'] ?? 0;
    _amountController = TextEditingController(text: initialAmount.toString());
    _fetchAgentGst();
  }

  Future<void> _fetchAgentGst() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return;
      final agentId = user.userMetadata?['agent_id'] ?? user.id;
      final data = await _supabase.from('agents').select('metadata').eq('id', agentId).single();
      if (data['metadata']?['gst_details'] != null) {
        setState(() {
          _agentGst = data['metadata']['gst_details'];
        });
      }
    } catch (e) {
      debugPrint("Error fetching GST info: $e");
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    setState(() => _isSubmitting = true);
    try {
      final tableName = widget.itemType == 'property' ? 'flats' : 'tenants';
      final amount = double.tryParse(_amountController.text) ?? 0;

      if (_isClosed) {
        // Create Deal Record
        final user = _supabase.auth.currentUser;
        final agentId = user?.userMetadata?['agent_id'] ?? user?.id;

        await _supabase.from('deal_closures').insert({
          'agent_id': agentId,
          widget.itemType == 'property' ? 'property_id' : 'tenant_id': widget.item['id'],
          'bhk_type': "${widget.item['bhk_type']} BHK",
          'furnishing_type': widget.item['furnishing_type'] ?? 'unfurnished',
          'location': widget.item['location'] ?? 'Unknown',
          'rent_amount': amount,
          'deal_status': 'closed',
          'deal_type': widget.itemType == 'property' ? 'property_rented' : 'tenant_matched',
          'deal_closed_date': _selectedDate.toIso8601String(),
          'deal_month': _selectedDate.month,
          'deal_year': _selectedDate.year,
          'recorded_at': DateTime.now().toIso8601String(),
        });

        // Delete Original Record
        await _supabase.from(tableName).delete().eq('id', widget.item['id']);
      } else {
        // Just Delete
        await _supabase.from(tableName).delete().eq('id', widget.item['id']);
      }

      setState(() {
        _isSuccess = true;
        _isSubmitting = false;
      });
      widget.onSuccess();
      
      if (!_isClosed) {
        Navigator.pop(context);
      }
    } catch (e) {
      setState(() => _isSubmitting = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isSuccess) return _buildSuccessContent();

    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 32,
        left: 24, right: 24, top: 12,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 24),
          const Text('Mark Deal Status', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 24),

          // Status Toggle
          Row(
            children: [
              _buildStatusOption('Closed', true, Colors.indigo),
              const SizedBox(width: 12),
              _buildStatusOption('Not Closed', false, Colors.red),
            ],
          ),
          const SizedBox(height: 24),

          if (_isClosed) ...[
            // Date Picker
            InkWell(
              onTap: () async {
                final date = await showDatePicker(
                  context: context,
                  initialDate: _selectedDate,
                  firstDate: DateTime(2020),
                  lastDate: DateTime.now(),
                );
                if (date != null) setState(() => _selectedDate = date);
              },
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: Colors.grey[50], borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade200)),
                child: Row(
                  children: [
                    const Icon(AppIcons.calendar, size: 20, color: Colors.indigo),
                    const SizedBox(width: 12),
                    Text(DateFormat('dd MMMM yyyy').format(_selectedDate), style: const TextStyle(fontWeight: FontWeight.w500)),
                    const Spacer(),
                    const Icon(AppIcons.chevronDown, size: 16, color: Colors.grey),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Amount Input
            TextField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: widget.itemType == 'property' ? 'Rent Amount' : 'Final Budget',
                prefixText: '₹ ',
                filled: true,
                fillColor: Colors.grey[50],
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade200)),
              ),
            ),
          ] else
            const Text(
              'This will permanently delete the record without recording a deal closure.',
              style: TextStyle(color: Colors.red, fontSize: 13),
            ),

          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton(
              onPressed: _isSubmitting ? null : _handleSubmit,
              style: ElevatedButton.styleFrom(
                backgroundColor: _isClosed ? Colors.indigo : Colors.red,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: _isSubmitting 
                  ? const CircularProgressIndicator(color: Colors.white)
                  : Text(_isClosed ? 'Mark as Closed' : 'Delete Record', style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusOption(String title, bool val, Color color) {
    bool active = _isClosed == val;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _isClosed = val),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: active ? color : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: active ? color : Colors.grey.shade300),
          ),
          alignment: Alignment.center,
          child: Text(title, style: TextStyle(color: active ? Colors.white : Colors.grey[600], fontWeight: FontWeight.bold)),
        ),
      ),
    );
  }

  Widget _buildSuccessContent() {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(AppIcons.checkCircle2, size: 64, color: Colors.green),
          const SizedBox(height: 24),
          const Text('Success!', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          const Text('Deal has been closed successfully.', style: TextStyle(color: Colors.grey), textAlign: TextAlign.center),
          const SizedBox(height: 32),
          if (_agentGst?['is_gst_enabled'] == true) ...[
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton.icon(
                onPressed: () {
                  GstInvoiceService.generateAndDisplayInvoice(
                    agentGst: _agentGst!,
                    tenantName: widget.itemType == 'tenant' ? widget.item['name'] : 'Tenant',
                    propertyInfo: widget.itemType == 'property' ? widget.item['flat_no'] : "${widget.item['bhk_type']} BHK",
                    amount: double.tryParse(_amountController.text) ?? 0,
                    date: _selectedDate,
                  );
                },
                icon: const Icon(AppIcons.fileText),
                label: const Text('Generate GST Invoice', style: TextStyle(fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.indigo,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          SizedBox(
            width: double.infinity,
            height: 54,
            child: OutlinedButton(
              onPressed: () => Navigator.pop(context),
              style: OutlinedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              child: const Text('Done'),
            ),
          ),
        ],
      ),
    );
  }
}
