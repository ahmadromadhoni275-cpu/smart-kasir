import 'package:flutter/material.dart';
import '../core/network/dio_client.dart';
import '../core/services/return_service.dart';
import '../core/theme/tema.dart';
import '../models/auth_models.dart';
import '../models/return_models.dart';
import '../widgets/glass_card.dart';

class HalamanDetailRetur extends StatefulWidget {
  final StoreModel store;
  final int returnId;

  const HalamanDetailRetur({
    super.key,
    required this.store,
    required this.returnId,
  });

  @override
  State<HalamanDetailRetur> createState() => _HalamanDetailReturState();
}

class _HalamanDetailReturState extends State<HalamanDetailRetur> {
  final _service = ReturnService();
  ReturnModel? _data;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final res = await _service.getReturnDetail(widget.returnId);
      if (mounted) {
        setState(() {
          _data = res;
          _loading = false;
        });
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('Detail Retur', style: TextStyle(fontWeight: FontWeight.w800))),
      body: CrystalBackground(
        child: SafeArea(
          child: _loading
              ? const Center(child: CircularProgressIndicator(color: AppColors.smartBlue))
              : _error != null
                  ? Center(child: Text(_error!))
                  : ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        GlassCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(_data!.returnNumber,
                                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.error)),
                              Text('Invoice: ${_data!.invoiceNumber}', style: const TextStyle(fontWeight: FontWeight.w700)),
                              Text('Diproses oleh: ${_data!.userName} • ${_data!.createdAt}',
                                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                              const SizedBox(height: 8),
                              Text('Alasan: ${_data!.reason}', style: const TextStyle(fontSize: 13)),
                              const Divider(height: 20),
                              ..._data!.items.map((it) => Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 4),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(child: Text('${it.productName} (${it.quantity}x)')),
                                        Text('Rp ${it.amount.toStringAsFixed(0)}',
                                            style: const TextStyle(fontWeight: FontWeight.w800)),
                                      ],
                                    ),
                                  )),
                              const Divider(height: 20),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text('Total Refund (${_data!.refundMethod})',
                                      style: const TextStyle(fontWeight: FontWeight.w800)),
                                  Text(
                                    'Rp ${_data!.totalAmount.toStringAsFixed(0)}',
                                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: AppColors.error),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
        ),
      ),
    );
  }
}
