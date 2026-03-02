import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../widgets/app_icons.dart';

class GstSettingsPage extends StatefulWidget {
  final Map<String, dynamic> agentData;
  const GstSettingsPage({super.key, required this.agentData});

  @override
  State<GstSettingsPage> createState() => _GstSettingsPageState();
}

class _GstSettingsPageState extends State<GstSettingsPage> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _companyNameController;
  late TextEditingController _gstNumberController;
  late TextEditingController _addressController;
  late TextEditingController _stateCodeController;
  bool _isGstEnabled = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    final gst = widget.agentData['metadata']?['gst_details'];
    _isGstEnabled = gst?['is_gst_enabled'] ?? false;
    _companyNameController = TextEditingController(text: gst?['company_name'] ?? '');
    _gstNumberController = TextEditingController(text: gst?['gst_number'] ?? '');
    _addressController = TextEditingController(text: gst?['company_address'] ?? '');
    _stateCodeController = TextEditingController(text: gst?['state_code'] ?? '');
  }

  @override
  void dispose() {
    _companyNameController.dispose();
    _gstNumberController.dispose();
    _addressController.dispose();
    _stateCodeController.dispose();
    super.dispose();
  }

  Future<void> _saveSettings() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      final supabase = Supabase.instance.client;
      final metadata = Map<String, dynamic>.from(widget.agentData['metadata'] ?? {});
      metadata['gst_details'] = {
        'is_gst_enabled': _isGstEnabled,
        'company_name': _companyNameController.text.trim(),
        'gst_number': _gstNumberController.text.trim().toUpperCase(),
        'company_address': _addressController.text.trim(),
        'state_code': _stateCodeController.text.trim(),
      };

      await supabase.from('agents').update({
        'metadata': metadata,
      }).eq('id', widget.agentData['id']);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('GST Settings updated successfully')),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text('GST Settings', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Enable GST Invoicing', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          SizedBox(height: 4),
                          Text('Add tax details to your invoices', style: TextStyle(color: Colors.grey, fontSize: 13)),
                        ],
                      ),
                    ),
                    Switch(
                      value: _isGstEnabled,
                      activeColor: Colors.indigo,
                      onChanged: (val) => setState(() => _isGstEnabled = val),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              if (_isGstEnabled) ...[
                _buildField('Company Name *', _companyNameController, 'Enter legal business name'),
                const SizedBox(height: 16),
                _buildField('GST Number *', _gstNumberController, '27AAAAA0000A1Z5'),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(child: _buildField('State Code *', _stateCodeController, 'e.g. 27')),
                    const SizedBox(width: 16),
                    const Spacer(),
                  ],
                ),
                const SizedBox(height: 16),
                _buildField('Company Address *', _addressController, 'Full business address', maxLines: 3),
                const SizedBox(height: 32),
              ],
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _saveSettings,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.indigo,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                  child: _isLoading 
                    ? const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Text('Save GST Settings', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildField(String label, TextEditingController controller, String hint, {int maxLines = 1}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.black87)),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade200)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade200)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.indigo, width: 1.5)),
          ),
          validator: (val) => _isGstEnabled && (val == null || val.isEmpty) ? 'Field is required' : null,
        ),
      ],
    );
  }
}
