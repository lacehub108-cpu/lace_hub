import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/order_model.dart';
import '../../services/firebase_service.dart';

class AdminOrderHistoryScreen extends StatefulWidget {
  const AdminOrderHistoryScreen({super.key});

  @override
  State<AdminOrderHistoryScreen> createState() => _AdminOrderHistoryScreenState();
}

class _AdminOrderHistoryScreenState extends State<AdminOrderHistoryScreen> {
  Map<String, String> _partyNamesByCustomerId = {};

  @override
  void initState() {
    super.initState();
    _loadCustomerPartyNames();
  }

  Future<void> _loadCustomerPartyNames() async {
    try {
      final snap = await FirebaseFirestore.instance.collection('customers').get();
      final map = <String, String>{};
      for (final doc in snap.docs) {
        final data = doc.data();
        final party = (data['partyName'] ?? '').toString().trim();
        final name = (data['name'] ?? '').toString().trim();
        if (party.isNotEmpty) {
          map[doc.id] = party;
        } else if (name.isNotEmpty) {
          map[doc.id] = name;
        }
      }
      if (mounted) {
        setState(() => _partyNamesByCustomerId = map);
      }
    } catch (_) {
      // જો customers કલેક્શન ન હોય કે વાંચવામાં તકલીફ પડે તો fallback તરીકે order માંથી નામ લેવાશે
    }
  }

  String _formatDateTime(DateTime dt) {
    final local = dt.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final year = local.year;
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$day/$month/$year • $hour:$minute';
  }

  String _partyKeyForOrder(OrderModel ord) {
    final fromMap = _partyNamesByCustomerId[ord.customerId]?.trim();
    if (fromMap != null && fromMap.isNotEmpty) {
      return fromMap;
    }
    if (ord.customerName.trim().isNotEmpty) {
      return ord.customerName.trim();
    }
    if (ord.phone.trim().isNotEmpty) {
      return ord.phone.trim();
    }
    return 'Unknown Party';
  }

  Future<void> _confirmDeleteOrder(BuildContext context, OrderModel ord) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('ઓર્ડર ડિલીટ કરો?'),
        content: Text(
          '${ord.laceName} (Qty: ${ord.quantity}) નો આ ઓર્ડર કાયમી ડિલીટ કરવો છે?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('No'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Yes', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (shouldDelete == true) {
      await FirebaseService.deleteOrder(ord.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('ઓર્ડર ડિલીટ થઈ ગયો')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Order History'),
        centerTitle: true,
      ),
      body: StreamBuilder<List<OrderModel>>(
        stream: FirebaseService.getOrdersStream(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('કોઈ ઓર્ડર મળેલો નથી'));
          }

          final allOrders = snapshot.data!;

          // પાર્ટી/ગ્રાહક પ્રમાણે ઓર્ડર ગ્રુપ કરો
          final groupedByParty = <String, List<OrderModel>>{};
          for (final ord in allOrders) {
            final key = _partyKeyForOrder(ord);
            groupedByParty.putIfAbsent(key, () => []).add(ord);
          }

          final partyKeys = groupedByParty.keys.toList()..sort();

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: partyKeys.length,
            itemBuilder: (context, index) {
              final party = partyKeys[index];
              final orders = groupedByParty[party]!;
              final totalOrders = orders.length;
              final totalQty = orders.fold<int>(
                0,
                (sum, item) => sum + item.quantity,
              );
              final phone = orders.first.phone;

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ExpansionTile(
                  leading: const CircleAvatar(
                    child: Icon(Icons.store),
                  ),
                  title: Text(
                    party,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  subtitle: Text(
                    'ઓર્ડર: $totalOrders  •  કુલ Qty: $totalQty pcs${phone.isNotEmpty ? '  •  $phone' : ''}',
                  ),
                  children: orders.map((ord) {
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      leading: ord.imagePath.isNotEmpty
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: Image.memory(
                                base64Decode(ord.imagePath),
                                width: 48,
                                height: 48,
                                fit: BoxFit.cover,
                              ),
                            )
                          : const Icon(Icons.shopping_bag),
                      title: Text(
                        '${ord.laceName} (Design: ${ord.designNumber})',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        'Qty: ${ord.quantity} pcs  •  Status: ${ord.status.toUpperCase()}\n${_formatDateTime(ord.createdAt)}',
                      ),
                      isThreeLine: true,
                      trailing: IconButton(
                        icon: const Icon(
                          Icons.delete,
                          color: Colors.red,
                        ),
                        onPressed: () => _confirmDeleteOrder(context, ord),
                      ),
                    );
                  }).toList(),
                ),
              );
            },
          );
        },
      ),
    );
  }
}