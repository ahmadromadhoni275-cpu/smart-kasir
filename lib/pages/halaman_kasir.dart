import 'package:flutter/material.dart';
import '../core/network/dio_client.dart';
import '../core/services/payment_method_service.dart';
import '../core/services/product_service.dart';
import '../core/services/shift_service.dart';
import '../core/services/transaction_service.dart';
import '../core/theme/tema.dart';
import '../models/auth_models.dart';
import '../models/payment_method_models.dart';
import '../models/product_models.dart';
import '../models/shift_models.dart';
import '../models/transaction_models.dart';
import '../widgets/glass_card.dart';
import '../widgets/popup_notifikasi.dart';
import 'dialog_konfirmasi_pembayaran.dart';
import 'dialog_pembayaran.dart';
import 'halaman_hasil_transaksi.dart';
import 'halaman_shift.dart';

class HalamanKasir extends StatefulWidget {
  final StoreModel store;
  const HalamanKasir({super.key, required this.store});

  @override
  State<HalamanKasir> createState() => _HalamanKasirState();
}

class _HalamanKasirState extends State<HalamanKasir> {
  final _productService = ProductService();
  final _shiftService = ShiftService();
  final _pmService = PaymentMethodService();
  final _txService = TransactionService();
  final _searchCtrl = TextEditingController();

  ShiftModel? _activeShift;
  List<CategoryModel> _categories = [];
  List<ProductModel> _products = [];
  List<ProductModel> _services = [];
  List<PaymentMethodModel> _paymentMethods = [];

  final List<CartItem> _cart = [];
  int? _selectedCategoryId;
  bool _loading = true;
  String? _error;

  // Pengaturan pesanan
  String _orderType = 'TAKEAWAY';
  String _tableName = '';
  double _discount = 0;
  double _tax = 0;
  String _notes = '';
  String? _pendingIdempotencyKey;

  @override
  void initState() {
    super.initState();
    _initData();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _initData() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final shift = await _shiftService.getActiveShift();
      if (!mounted) return;
      if (shift == null) {
        setState(() {
          _activeShift = null;
          _loading = false;
        });
        return;
      }

      final cats = await _productService.getCategories(onlyActive: true);
      final prodRes = await _productService.getProducts(page: 1, perPage: 60);
      final pms = await _pmService.getPaymentMethods(onlyActive: true);
      List<ProductModel> svcs = [];
      if (widget.store.enableServices) {
        final svcRes = await _productService.getServices(page: 1, perPage: 50);
        svcs = svcRes.items;
      }

      if (!mounted) return;
      setState(() {
        _activeShift = shift;
        _categories = cats;
        _products = prodRes.items;
        _services = svcs;
        _paymentMethods = pms;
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

  Future<void> _reloadProducts() async {
    try {
      final res = await _productService.getProducts(
        page: 1,
        perPage: 60,
        search: _searchCtrl.text,
        categoryId: _selectedCategoryId,
      );
      if (mounted) setState(() => _products = res.items);
    } catch (_) {}
  }

  double get _subtotal => _cart.fold(0.0, (sum, e) => sum + e.lineSubtotal);
  double get _grandTotal => (_subtotal - _discount + _tax).clamp(0.0, double.infinity);
  int get _totalQty => _cart.fold(0, (sum, e) => sum + e.quantity);

  void _addToCart(ProductModel item) {
    final idx = _cart.indexWhere((c) => c.product.productId == item.productId);
    if (idx >= 0) {
      final currentQty = _cart[idx].quantity;
      if (!item.isService && currentQty + 1 > item.stock) {
        PopupNotifikasi.show(
          context,
          type: NotificationType.warning,
          title: 'Stok Terbatas',
          message: 'Stok "${item.name}" hanya tersedia ${item.stock} ${item.unit}.',
        );
        return;
      }
      setState(() {
        _cart[idx].quantity++;
        _pendingIdempotencyKey = null;
      });
    } else {
      if (!item.isService && item.stock <= 0) {
        PopupNotifikasi.show(
          context,
          type: NotificationType.warning,
          title: 'Stok Habis',
          message: 'Produk "${item.name}" sedang kosong.',
        );
        return;
      }
      setState(() {
        _cart.add(CartItem(product: item));
        _pendingIdempotencyKey = null;
      });
    }
  }

  void _updateQty(int index, int delta) {
    final item = _cart[index];
    final next = item.quantity + delta;
    if (next <= 0) {
      setState(() {
        _cart.removeAt(index);
        _pendingIdempotencyKey = null;
      });
      return;
    }
    if (!item.product.isService && next > item.product.stock) {
      PopupNotifikasi.show(
        context,
        type: NotificationType.warning,
        title: 'Stok Terbatas',
        message: 'Maksimal ${item.product.stock} ${item.product.unit}.',
      );
      return;
    }
    setState(() {
      item.quantity = next;
      _pendingIdempotencyKey = null;
    });
  }

  Future<void> _showAddServiceDialog() async {
    if (_services.isEmpty) {
      PopupNotifikasi.show(
        context,
        type: NotificationType.info,
        title: 'Belum Ada Layanan',
        message: 'Tambahkan layanan terlebih dahulu di menu Produk → Layanan.',
      );
      return;
    }

    await showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Pilih Layanan', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: _services.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (_, i) {
                  final s = _services[i];
                  return ListTile(
                    title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text('Rp ${s.sellingPrice.toStringAsFixed(0)} / ${s.unit}'),
                    trailing: const Icon(Icons.add_circle_rounded, color: AppColors.primaryEmerald),
                    onTap: () {
                      _addToCart(s);
                      Navigator.pop(ctx);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showOrderSettingsDialog() async {
    String tempType = _orderType;
    final tableCtrl = TextEditingController(text: _tableName);
    final discCtrl = TextEditingController(text: _discount.toStringAsFixed(0));
    final taxCtrl = TextEditingController(text: _tax.toStringAsFixed(0));
    final noteCtrl = TextEditingController(text: _notes);

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Pengaturan Pesanan'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: tempType,
                  decoration: const InputDecoration(labelText: 'Tipe Pesanan'),
                  items: const [
                    DropdownMenuItem(value: 'TAKEAWAY', child: Text('Takeaway (Bawa Pulang)')),
                    DropdownMenuItem(value: 'DINE_IN', child: Text('Dine In (Makan di Tempat)')),
                  ],
                  onChanged: (v) => setModal(() => tempType = v ?? 'TAKEAWAY'),
                ),
                if (widget.store.enableTableNumber && tempType == 'DINE_IN') ...[
                  const SizedBox(height: 10),
                  TextField(controller: tableCtrl, decoration: const InputDecoration(labelText: 'Nomor / Nama Meja')),
                ],
                const SizedBox(height: 10),
                TextField(
                  controller: discCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Diskon Transaksi (Rp)'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: taxCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Pajak (Rp)'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: noteCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Catatan Pesanan'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Terapkan')),
          ],
        ),
      ),
    );

    if (ok == true && mounted) {
      setState(() {
        _orderType = tempType;
        _tableName = tableCtrl.text.trim();
        _discount = double.tryParse(discCtrl.text.trim()) ?? 0;
        _tax = double.tryParse(taxCtrl.text.trim()) ?? 0;
        _notes = noteCtrl.text.trim();
        _pendingIdempotencyKey = null;
      });
    }
  }

  Future<void> _openPaymentFlow() async {
    if (_cart.isEmpty) return;

    final entries = await showModalBottomSheet<List<PaymentEntry>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DialogPembayaran(
        grandTotal: _grandTotal,
        availableMethods: _paymentMethods,
      ),
    );

    if (entries == null || entries.isEmpty || !mounted) return;

    // Jika ada metode non-tunai, wajib konfirmasi penerimaan terlebih dahulu
    final hasNonCash = entries.any((e) => e.method != 'CASH');
    if (hasNonCash) {
      final confirmed = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => DialogKonfirmasiPembayaran(
          grandTotal: _grandTotal,
          payments: entries,
        ),
      );
      if (confirmed != true || !mounted) return;
      for (final e in entries) {
        if (e.method != 'CASH') e.confirmed = true;
      }
    }

    _pendingIdempotencyKey ??= TransactionService.generateIdempotencyKey();

    PopupNotifikasi.showLoading(
      context,
      title: 'Memproses Transaksi...',
      message: 'Memvalidasi stok, harga, dan pembayaran di server.',
    );

    try {
      final result = await _txService.checkout(
        idempotencyKey: _pendingIdempotencyKey!,
        items: _cart,
        payments: entries,
        orderType: _orderType,
        discount: _discount,
        tax: _tax,
        tableName: _tableName,
        notes: _notes,
      );
      if (!mounted) return;
      PopupNotifikasi.close(context);

      // Reset keranjang setelah backend mengonfirmasi sukses
      setState(() {
        _cart.clear();
        _discount = 0;
        _tax = 0;
        _tableName = '';
        _notes = '';
        _pendingIdempotencyKey = null;
      });

      PopupNotifikasi.show(
        context,
        type: NotificationType.success,
        title: 'Transaksi Berhasil',
        message: 'Invoice ${result.invoiceNumber} telah tersimpan.',
        buttonText: 'Lihat Struk',
        onConfirm: () async {
          await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => HalamanHasilTransaksi(store: widget.store, transaction: result),
            ),
          );
          _reloadProducts();
        },
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      PopupNotifikasi.close(context);
      PopupNotifikasi.show(
        context,
        type: NotificationType.error,
        title: 'Checkout Gagal',
        message: e.message,
      );
    }
  }

  String _rp(double v) {
    final s = v.toStringAsFixed(0);
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      final idx = s.length - i;
      buf.write(s[i]);
      if (idx > 1 && idx % 3 == 1) buf.write('.');
    }
    return 'Rp $buf';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Kasir', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          if (widget.store.enableServices && _activeShift != null)
            IconButton(
              tooltip: 'Tambah Layanan',
              icon: const Icon(Icons.design_services_rounded),
              onPressed: _showAddServiceDialog,
            ),
          if (_activeShift != null)
            IconButton(
              tooltip: 'Pengaturan Pesanan',
              icon: const Icon(Icons.tune_rounded),
              onPressed: _showOrderSettingsDialog,
            ),
        ],
      ),
      body: CrystalBackground(
        child: SafeArea(
          child: _loading
              ? const Center(child: CircularProgressIndicator(color: AppColors.smartBlue))
              : _error != null
                  ? Center(child: Text(_error!))
                  : _activeShift == null
                      ? _buildShiftRequired()
                      : _buildPosBody(),
        ),
      ),
    );
  }

  Widget _buildShiftRequired() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: GlassCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_clock_rounded, size: 54, color: AppColors.warning),
              const SizedBox(height: 12),
              const Text(
                'Shift Belum Dibuka',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.textPrimary),
              ),
              const SizedBox(height: 6),
              const Text(
                'Buka shift kasir terlebih dahulu sebelum memproses transaksi.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 18),
              GradientButton(
                label: 'Buka Shift Sekarang',
                icon: Icons.play_arrow_rounded,
                onPressed: () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => HalamanShift(store: widget.store)),
                  );
                  _initData();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPosBody() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Column(
            children: [
              TextField(
                controller: _searchCtrl,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _reloadProducts(),
                decoration: InputDecoration(
                  hintText: 'Cari produk / scan barcode...',
                  prefixIcon: const Icon(Icons.search_rounded, color: AppColors.smartBlue),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.refresh_rounded),
                    onPressed: _reloadProducts,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 34,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    _chip('Semua', _selectedCategoryId == null, () {
                      setState(() => _selectedCategoryId = null);
                      _reloadProducts();
                    }),
                    ..._categories.map((c) => Padding(
                          padding: const EdgeInsets.only(left: 8),
                          child: _chip(c.name, _selectedCategoryId == c.categoryId, () {
                            setState(() => _selectedCategoryId = c.categoryId);
                            _reloadProducts();
                          }),
                        )),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _products.isEmpty
              ? const Center(child: Text('Produk tidak ditemukan'))
              : GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 1.25,
                  ),
                  itemCount: _products.length,
                  itemBuilder: (_, i) {
                    final p = _products[i];
                    final inCart = _cart.where((c) => c.product.productId == p.productId).fold(0, (s, e) => s + e.quantity);
                    return GlassCard(
                      padding: const EdgeInsets.all(12),
                      borderRadius: 16,
                      onTap: () => _addToCart(p),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  p.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: AppColors.textPrimary),
                                ),
                              ),
                              if (inCart > 0)
                                CircleAvatar(
                                  radius: 12,
                                  backgroundColor: AppColors.smartBlue,
                                  child: Text('$inCart', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
                                ),
                            ],
                          ),
                          const Spacer(),
                          Text(
                            _rp(p.sellingPrice),
                            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: AppColors.smartBlue),
                          ),
                          Text(
                            'Stok: ${p.stock} ${p.unit}',
                            style: TextStyle(
                              fontSize: 11,
                              color: p.isLowStock ? AppColors.warning : AppColors.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
        if (_cart.isNotEmpty) _buildCartPanel(),
      ],
    );
  }

  Widget _chip(String label, bool active, VoidCallback onTap) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? AppColors.smartBlue : AppColors.cardSolid.withAlpha(200),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: active ? Colors.white : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }

  Widget _buildCartPanel() {
    return GlassCard(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      borderRadius: 22,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 150),
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: _cart.length,
              separatorBuilder: (_, __) => const Divider(height: 10),
              itemBuilder: (_, i) {
                final c = _cart[i];
                return Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(c.product.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                          Text(_rp(c.lineSubtotal), style: const TextStyle(fontSize: 12, color: AppColors.smartBlue, fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.remove_circle_outline, color: AppColors.error),
                      onPressed: () => _updateQty(i, -1),
                    ),
                    Text('${c.quantity}', style: const TextStyle(fontWeight: FontWeight.w900)),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.add_circle_outline, color: AppColors.primaryEmerald),
                      onPressed: () => _updateQty(i, 1),
                    ),
                  ],
                );
              },
            ),
          ),
          const Divider(height: 16),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('$_totalQty Item • $_orderType',
                        style: const TextStyle(fontSize: 11, color: AppColors.textSecondary, fontWeight: FontWeight.w700)),
                    Text(_rp(_grandTotal),
                        style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: AppColors.textPrimary)),
                  ],
                ),
              ),
              SizedBox(
                width: 150,
                child: GradientButton(
                  label: 'Bayar',
                  icon: Icons.payments_rounded,
                  height: 46,
                  onPressed: _openPaymentFlow,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
