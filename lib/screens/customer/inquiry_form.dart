import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../models/lace_model.dart';
import '../../models/inquiry_model.dart';
import '../../models/order_model.dart';
import '../../services/firebase_service.dart';
import 'customer_auth_screen.dart';

class InquiryFormScreen extends StatefulWidget {
  final LaceModel lace;
  final bool isOrder;
  const InquiryFormScreen({
    super.key,
    required this.lace,
    required this.isOrder,
  });

  @override
  State<InquiryFormScreen> createState() => _InquiryFormScreenState();
}

class _InquiryFormScreenState extends State<InquiryFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _qty = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    _qty.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    // લોગિન ચેક કરી
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ઓર્ડર કરવા પહેલા લોગિન કરો')),
      );
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const CustomerAuthScreen()),
      );
      return;
    }

    setState(() => _isLoading = true);
    final id = DateTime.now().millisecondsSinceEpoch.toString();

    try {
      if (widget.isOrder) {
        await FirebaseService.addOrder(
          OrderModel(
            id: id,
            customerId: user.uid, // <-- યુઝર આઈડી પાસ કરી
            laceId: widget.lace.id,
            designNumber: widget.lace.designNumber,
            laceName: widget.lace.name,
            imagePath: widget.lace.imagePath,
            customerName: _name.text.trim(),
            phone: _phone.text.trim(),
            address: _address.text.trim(),
            quantity: int.tryParse(_qty.text.trim()) ?? 1,
            status: 'pending',
            isRead: false,
            createdAt: DateTime.now(),
          ),
        );
      } else {
        await FirebaseService.addInquiry(
          InquiryModel(
            id: id,
            customerId: user.uid, // <-- યુઝર આઈડી પાસ કરી
            laceId: widget.lace.id,
            designNumber: widget.lace.designNumber,
            laceName: widget.lace.name,
            imagePath: widget.lace.imagePath,
            customerName: _name.text.trim(),
            phone: _phone.text.trim(),
            address: _address.text.trim(),
            status: 'pending',
            isRead: false,
            createdAt: DateTime.now(),
          ),
        );
      }

      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isOrder
                ? 'ઓર્ડર સફળતાપૂર્વક મોકલાયો!'
                : 'ઈન્ક્વાયરી સફળતાપૂર્વક મોકલાઈ!',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isOrder ? 'WhatsApp Order' : 'WhatsApp Inquiry'),
        centerTitle: true,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Icon(
                  widget.isOrder ? Icons.shopping_cart : Icons.message,
                  size: 60,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(height: 30),
                _buildTextField(_name, 'Full Name', Icons.person),
                const SizedBox(height: 16),
                _buildTextField(
                  _phone,
                  'Phone Number',
                  Icons.phone,
                  keyboard: TextInputType.phone,
                ),
                const SizedBox(height: 16),
                _buildTextField(
                  _address,
                  'Address',
                  Icons.location_on,
                  maxLines: 2,
                ),
                const SizedBox(height: 16),
                if (widget.isOrder) ...[
                  _buildTextField(
                    _qty,
                    'Quantity (pieces)',
                    Icons.numbers,
                    keyboard: TextInputType.number,
                  ),
                  const SizedBox(height: 30),
                ] else
                  const SizedBox(height: 14),
                SizedBox(
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : Text(
                            widget.isOrder ? 'Place Order' : 'Send Inquiry',
                            style: const TextStyle(fontSize: 18),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(
    TextEditingController ctrl,
    String label,
    IconData icon, {
    TextInputType? keyboard,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: ctrl,
      keyboardType: keyboard,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      validator: validator ??
          (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
    );
  }
}