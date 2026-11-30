import 'package:flutter/material.dart';
import '../core/network/dio_client.dart';
import '../core/services/return_service.dart';
import '../core/theme/tema.dart';
import '../models/auth_models.dart';
import '../models/return_models.dart';
import '../widgets/glass_card.dart';
import 'halaman_detail_retur.dart';

class HalamanRiwayatRetur extends StatefulWidget {
  final StoreModel store;
  const HalamanRiwayatRetur({super.key, required this.store});

  @override
  State<HalamanRiwayatRetur> createState() => _HalamanRiwayatReturState();
}

class _HalamanRiwayatReturState extends State<HalamanRiwayatRetur> {
  final _service = ReturnService();
  List<ReturnModel> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await _service.getReturns();
      if (!mounted) return;
      setState(() {
        _items = res.items;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('Riwayat Retur', style: TextStyle(fontWeight: FontWeight.w800))),
      body: CrystalBackground(
        child: SafeArea(
          child: _loading
              ? const Center(child: CircularProgressIndicator(color: AppColors.smartBlue))
              : _error != null
                  ? Center(child: Text(_error!))
                  : _items.isEmpty
                      ? const Center(child: Text('Belum ada riwayat retur'))
                      : RefreshIndicator(
                          onRefresh: _load,
                          child: ListView.separated(
                            padding: const EdgeInsets.all(16),
                            itemCount: _items.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 10),
                            itemBuilder: (_, i) {
                              final r = _items[i];
                              return GlassCard(
                                padding: const EdgeInsets.all(14),
                                borderRadius: 16,
                                onTap: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => HalamanDetailRetur(store: widget.store, returnId: r.returnId),
                                    ),
                                  );
                                },
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(r.returnNumber, style: const TextStyle(fontWeight: FontWeight.w800)),
                                          Text('Inv: ${r.invoiceNumber} • ${r.refundMethod}',
                                              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                                          Text(r.createdAt, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                                        ],
                                      ),
                                    ),
                                    Text(
                                      '-Rp ${r.totalAmount.toStringAsFixed(0)}',
                                      style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.error),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
        ),
      ),
    );
  }
}
