import 'package:flutter/material.dart';
import '../core/network/dio_client.dart';
import '../core/services/payment_method_service.dart';
import '../core/services/product_service.dart';
import '../core/services/shift_service.dart';
import '../core/services/subscription_service.dart';
import '../core/services/transaction_service.dart';
import '../core/theme/tema.dart';
import '../models/auth_models.dart';
import '../models/customer_models.dart';
import '../models/payment_method_models.dart';
import '../models/product_models.dart';
import '../models/shift_models.dart';
import '../models/transaction_models.dart';
import '../widgets/barcode_scanner_dialog.dart';
import '../widgets/dialog_pilih_pelanggan.dart';
import '../widgets/glass_card.dart';
import '../widgets/popup_notifikasi.dart';
import 'dialog_konfirmasi_pembayaran.dart';
import 'dialog_pembayaran.dart';
import 'halaman_hasil_transaksi.dart';
import 'halaman_langganan.dart';
import 'halaman_shift.dart';

class HalamanKasir extends StatefulWidget {
  final StoreModel store;
  final VoidCallback? onOpenSubscription;

  const HalamanKasir({
    super.key,
    required this.store,
    this.onOpenSubscription,
  });

  @override
  State<HalamanKasir> createState() => _HalamanKasirState();
}

class _HalamanKasirState extends State<HalamanKasir> {
  final _productService = ProductService();
  final _shiftService = ShiftService();
  final _pmService = PaymentMethodService();
  final _txService = TransactionService();
  final _searchCtrl = TextEditingController();
  final _tableCtrl = TextEditingController();

  ShiftModel? _activeShift;
  List<CategoryModel> _categories = [];
  List<ProductModel> _products = [];
  List<ProductModel> _services = [];
  List<PaymentMethodModel> _paymentMethods = [];

  final List<CartItem> _cart = [];
  CustomerModel? _selectedCustomer;
  int? _selectedCategoryId;
  bool _loading = true;
  bool _subscriptionActive = true;
  String? _error;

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
    _tableCtrl.dispose();
    super.dispose();
  }

  Future<void> _initData() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final subData = await SubscriptionService().getOverview();
      final subActive = subData?['current']?['has_active_subscription'] == true;
      if (!mounted) return;
      if (!subActive) {
        setState(() {
          _subscriptionActive = false;
          _loading = false;
        });
        return;
      }
      _subscriptionActive = true;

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
      final prodRes = await _productService.getProducts(page: 1, perPage: 80);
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
        perPage: 80,
        search: _searchCtrl.text,
        categoryId: _selectedCategoryId,
      );
      if (mounted) setState(() => _products = res.items);
    } catch (_) {}
  }

  Future<void> _pickCustomer() async {
    final chosen = await showDialog<CustomerModel>(
      context: context,
      builder: (_) => DialogPilihPelanggan(selected: _selectedCustomer),
    );
    if (chosen != null && mounted) {
      setState(() {
        _selectedCustomer = chosen;
        _pendingIdempotencyKey = null;
      });
    }
  }

  Future<void> _scanBarcodeAndAdd() async {
    final code = await BarcodeScannerPage.scan(context);
    if (code == null || code.isEmpty || !mounted) return;

    ProductModel? found;
    for (final p in _products) {
      if (p.barcode == code || p.sku == code) {
        found = p;
        break;
      }
    }

    if (found == null) {
      try {
        final res = await _productService.getProducts(page: 1, perPage: 10, search: code);
        for (final p in res.items) {
          if (p.barcode == code || p.sku == code) {
            found = p;
            break;
          }
        }
        found ??= res.items.isNotEmpty ? res.items.first : null;
      } catch (_) {}
    }

    if (!mounted) return;
    if (found == null) {
      PopupNotifikasi.show(
        context,
        type: NotificationType.warning,
        title: 'Produk Tidak Ditemukan',
        message: 'Tidak ada produk dengan barcode/SKU "$code".',
      );
      return;
    }

    _addToCart(found);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${found.name} ditambahkan ke keranjang'),
        duration: const Duration(seconds: 1),
      ),
    );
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
        _cart.add(CartItem(product: item, orderType: 'TAKEAWAY'));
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
        message: 'Tambahkan layanan terlebih dahulu di menu Layanan.',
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
            const Text('Tambah Jasa / Layanan', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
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

  Future<void> _showDiscountTaxDialog() async {
    final discCtrl = TextEditingController(text: _discount.toStringAsFixed(0));
    final taxCtrl = TextEditingController(text: _tax.toStringAsFixed(0));
    final noteCtrl = TextEditingController(text: _notes);

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Diskon, Pajak & Catatan'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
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
          ElevatedButton(
            style: ElevatedButton.styleFrom(minimumSize: const Size(0, 40)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Terapkan'),
          ),
        ],
      ),
    );

    if (ok == true && mounted) {
      setState(() {
        _discount = double.tryParse(discCtrl.text.trim()) ?? 0;
        _tax = double.tryParse(taxCtrl.text.trim()) ?? 0;
        _notes = noteCtrl.text.trim();
        _pendingIdempotencyKey = null;
      });
    }
  }

  Future<void> _openPaymentFlow() async {
    if (_cart.isEmpty) return;

    final payResult = await showModalBottomSheet<PaymentDialogResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DialogPembayaran(
        grandTotal: _grandTotal,
        availableMethods: _paymentMethods,
        customer: _selectedCustomer,
      ),
    );

    if (payResult == null || !mounted) return;
    final entries = payResult.payments;

    final hasNonCash = entries.any((e) => e.method != 'CASH');
    if (hasNonCash) {
      final confirmed = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => DialogKonfirmasiPembayaran(
          grandTotal: _grandTotal + payResult.settleDebtAmount,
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
        orderType: widget.store.enableOrderType ? 'ENABLED' : 'TAKEAWAY',
        discount: _discount,
        tax: _tax,
        tableName: widget.store.enableTableNumber ? _tableCtrl.text.trim() : null,
        notes: _notes,
        customerId: _selectedCustomer?.customerId,
        allowDebt: payResult.allowDebt,
        settleDebtAmount: payResult.settleDebtAmount,
      );
      if (!mounted) return;
      PopupNotifikasi.close(context);

      final extraMsg = payResult.newDebtAmount > 0
          ? '\nKasbon dicatat: ${_rp(payResult.newDebtAmount)}'
          : (payResult.settleDebtAmount > 0
              ? '\nBon lama dilunasi: ${_rp(payResult.settleDebtAmount)}'
              : '');

      setState(() {
        _cart.clear();
        _discount = 0;
        _tax = 0;
        _tableCtrl.clear();
        _notes = '';
        _selectedCustomer = null;
        _pendingIdempotencyKey = null;
      });

      PopupNotifikasi.show(
        context,
        type: NotificationType.success,
        title: 'Transaksi Berhasil',
        message: 'Invoice ${result.invoiceNumber} telah tersimpan.$extraMsg',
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
      backgroundColor: Colors.transparent,
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.smartBlue))
          : _error != null
              ? Center(child: Text(_error!))
              : !_subscriptionActive
                  ? _buildSubscriptionExpired()
                  : _activeShift == null
                      ? _buildShiftRequired()
                      : _buildPosBody(),
    );
  }

  Widget _buildSubscriptionExpired() {
    final isOwner = widget.store.role == 'OWNER';
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: GlassCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_outline_rounded, size: 58, color: AppColors.error),
              const SizedBox(height: 12),
              const Text(
                'Masa Aktif Langganan Habis',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.textPrimary),
              ),
              const SizedBox(height: 8),
              Text(
                isOwner
                    ? 'Halaman Kasir dikunci sementara karena masa aktif paket telah berakhir. Perpanjang langganan untuk kembali bertransaksi.'
                    : 'Halaman Kasir dikunci sementara karena masa aktif langganan toko telah habis. Silakan hubungi Pemilik Toko (Owner) untuk perpanjangan.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, height: 1.5, color: AppColors.textSecondary),
              ),
              if (isOwner) ...[
                const SizedBox(height: 18),
                GradientButton(
                  label: 'Perpanjang Langganan',
                  icon: Icons.workspace_premium_rounded,
                  onPressed: () {
                    if (widget.onOpenSubscription != null) {
                      widget.onOpenSubscription!();
                    } else {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => HalamanLangganan(store: widget.store)),
                      );
                    }
                  },
                ),
              ],
            ],
          ),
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
              const Text('Shift Belum Dibuka',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.textPrimary)),
              const SizedBox(height: 6),
              const Text('Buka shift kasir terlebih dahulu sebelum memproses transaksi.',
                  textAlign: TextAlign.center, style: TextStyle(color: AppColors.textSecondary)),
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
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 8),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchCtrl,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (_) => _reloadProducts(),
                      decoration: InputDecoration(
                        hintText: 'Cari produk / SKU / barcode...',
                        prefixIcon: const Icon(Icons.search_rounded, color: AppColors.smartBlue),
                        suffixIcon: IconButton(
                          tooltip: 'Scan Barcode',
                          icon: const Icon(Icons.qr_code_scanner_rounded, color: AppColors.smartBlue),
                          onPressed: _scanBarcodeAndAdd,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GlassCard(
                    padding: const EdgeInsets.all(12),
                    borderRadius: 14,
                    onTap: _pickCustomer,
                    child: Icon(
                      _selectedCustomer != null
                          ? Icons.person_rounded
                          : Icons.person_add_alt_1_rounded,
                      size: 22,
                      color: _selectedCustomer != null
                          ? AppColors.primaryEmerald
                          : AppColors.smartBlue,
                    ),
                  ),
                  const SizedBox(width: 8),
                  GlassCard(
                    padding: const EdgeInsets.all(12),
                    borderRadius: 14,
                    onTap: _showDiscountTaxDialog,
                    child: const Icon(Icons.discount_outlined, size: 22, color: AppColors.smartBlue),
                  ),
                ],
              ),
              if (_selectedCustomer != null) ...[
                const SizedBox(height: 8),
                GlassCard(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  borderRadius: 14,
                  onTap: _pickCustomer,
                  child: Row(
                    children: [
                      const Icon(Icons.person_rounded, size: 17, color: AppColors.smartBlue),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _selectedCustomer!.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
                        ),
                      ),
                      if (_selectedCustomer!.totalDebt > 0)
                        Container(
                          margin: const EdgeInsets.only(right: 6),
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.error.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'Bon: ${_rp(_selectedCustomer!.totalDebt)}',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: AppColors.error,
                            ),
                          ),
                        ),
                      InkWell(
                        onTap: () => setState(() => _selectedCustomer = null),
                        child: const Icon(Icons.close_rounded, size: 18, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
              ],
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
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 12),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    mainAxisExtent: 120,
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
                                child: Text(p.name,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: AppColors.textPrimary)),
                              ),
                              if (inCart > 0)
                                CircleAvatar(
                                  radius: 12,
                                  backgroundColor: AppColors.smartBlue,
                                  child: Text('$inCart',
                                      style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
                                ),
                            ],
                          ),
                          const Spacer(),
                          Text(_rp(p.sellingPrice),
                              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: AppColors.smartBlue)),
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
        if (_cart.isNotEmpty || widget.store.enableServices) _buildCartPanel(),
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
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: active ? Colors.white : AppColors.textPrimary),
        ),
      ),
    );
  }

  Widget _buildCartPanel() {
    return GlassCard(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      borderRadius: 22,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.store.enableServices || widget.store.enableTableNumber) ...[
            Row(
              children: [
                if (widget.store.enableServices)
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    icon: const Icon(Icons.design_services_rounded, size: 16),
                    label: const Text('+ Jasa', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                    onPressed: _showAddServiceDialog,
                  ),
                if (widget.store.enableServices && widget.store.enableTableNumber)
                  const SizedBox(width: 8),
                if (widget.store.enableTableNumber)
                  Expanded(
                    child: SizedBox(
                      height: 38,
                      child: TextField(
                        controller: _tableCtrl,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                        decoration: const InputDecoration(
                          hintText: 'No. Meja (cth: Meja 04)',
                          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          prefixIcon: Icon(Icons.table_restaurant_rounded, size: 16, color: AppColors.smartBlue),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
          ],

          if (_cart.isNotEmpty) ...[
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 165),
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
                            Text(_rp(c.lineSubtotal),
                                style: const TextStyle(fontSize: 12, color: AppColors.smartBlue, fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ),
                      if (widget.store.enableOrderType)
                        InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () {
                            setState(() {
                              c.orderType = c.orderType == 'DINE_IN' ? 'TAKEAWAY' : 'DINE_IN';
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: c.orderType == 'DINE_IN'
                                  ? AppColors.smartBlue.withAlpha(30)
                                  : AppColors.successBackground,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              c.orderType == 'DINE_IN' ? 'Dine-In' : 'Takeaway',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: c.orderType == 'DINE_IN'
                                    ? AppColors.smartBlue
                                    : AppColors.primaryEmerald,
                              ),
                            ),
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
            const Divider(height: 14),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('$_totalQty Item${_discount > 0 ? ' • Diskon ${_rp(_discount)}' : ''}',
                          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary, fontWeight: FontWeight.w700)),
                      Text(_rp(_grandTotal),
                          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: AppColors.textPrimary)),
                    ],
                  ),
                ),
                SizedBox(
                  width: 140,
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
        ],
      ),
    );
  }
}
