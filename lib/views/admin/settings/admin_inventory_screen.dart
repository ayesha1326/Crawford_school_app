import 'package:flutter/material.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/core/errors/firestore_error_handler.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';
import 'package:crawford_school_app/core/utils/responsive.dart';
import 'package:crawford_school_app/core/validators/form_validators.dart';
import 'package:crawford_school_app/data/models/inventory_model.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/data/repositories/inventory_repository.dart';
import 'package:crawford_school_app/core/services/session_controller.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/app/route_guards.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class AdminInventoryScreen extends StatefulWidget {
  const AdminInventoryScreen({Key? key}) : super(key: key);

  @override
  State<AdminInventoryScreen> createState() => _AdminInventoryScreenState();
}

class _AdminInventoryScreenState extends State<AdminInventoryScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _searchQuery = '';
  String _categoryFilter = 'All';
  String _statusFilter = 'All';

  bool get _isAdmin => SessionController.instance.role == PortalRole.admin;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _openAssetForm([InventoryAssetModel? existing]) async {
    final isEditing = existing != null;
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final assetIdCtrl = TextEditingController(text: existing?.assetId ?? '');
    final qtyCtrl = TextEditingController(
        text: existing != null ? existing.quantity.toString() : '1');
    final thresholdCtrl = TextEditingController(
        text: existing != null ? existing.minThreshold.toString() : '3');
    final priceCtrl = TextEditingController(
        text: existing != null ? existing.purchasePrice.toStringAsFixed(0) : '');
    final dateCtrl = TextEditingController(
      text: existing?.purchaseDate ?? AppFormatters.toDateKey(DateTime.now()),
    );
    final supplierCtrl = TextEditingController(text: existing?.supplier ?? '');
    final locationCtrl = TextEditingController(text: existing?.location ?? '');
    final deptCtrl =
        TextEditingController(text: existing?.assignedDepartment ?? '');
    final staffCtrl =
        TextEditingController(text: existing?.responsibleStaff ?? '');

    String category = existing?.category ?? InventoryAssetModel.categories.first;
    String condition =
        existing?.condition ?? InventoryAssetModel.conditions.first;
    bool isSaving = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.cardWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 18,
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        isEditing ? 'Update Asset / Stock' : 'Add Inventory Asset',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.darkNavy,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: isSaving ? null : () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Item / Asset Name *'),
                    validator: (v) => FormValidators.textLength(
                      v,
                      fieldName: 'Item name',
                      minLength: 2,
                      maxLength: 80,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: assetIdCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Asset ID *',
                            hintText: 'AST-001',
                          ),
                          validator: (v) => FormValidators.textLength(
                            v,
                            fieldName: 'Asset ID',
                            minLength: 2,
                            maxLength: 25,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: InventoryAssetModel.categories.contains(category)
                              ? category
                              : InventoryAssetModel.categories.first,
                          decoration:
                              const InputDecoration(labelText: 'Category *'),
                          items: InventoryAssetModel.categories
                              .map((c) => DropdownMenuItem(
                                    value: c,
                                    child: Text(c,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 12)),
                                  ))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setModalState(() => category = v);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: qtyCtrl,
                          enabled: !isEditing,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Quantity *'),
                          validator: (v) => FormValidators.validateNumericRange(
                            v,
                            fieldName: 'Quantity',
                            min: 0,
                            allowDecimal: false,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: thresholdCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              labelText: 'Low Stock Alert *'),
                          validator: (v) => FormValidators.validateNumericRange(
                            v,
                            fieldName: 'Alert threshold',
                            min: 0,
                            allowDecimal: false,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: priceCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              labelText: 'Purchase Price (PKR) *'),
                          validator: (v) => FormValidators.validateNumericRange(
                            v,
                            fieldName: 'Purchase price',
                            min: 0,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: dateCtrl,
                          decoration: const InputDecoration(
                              labelText: 'Purchase Date *'),
                          validator: (v) => FormValidators.requiredField(v,
                              fieldName: 'Purchase date'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: supplierCtrl,
                          decoration:
                              const InputDecoration(labelText: 'Supplier'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: InventoryAssetModel.conditions.contains(condition)
                              ? condition
                              : InventoryAssetModel.conditions.first,
                          decoration:
                              const InputDecoration(labelText: 'Condition *'),
                          items: InventoryAssetModel.conditions
                              .map((c) => DropdownMenuItem(
                                  value: c,
                                  child: Text(c,
                                      style: const TextStyle(fontSize: 12))))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setModalState(() => condition = v);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: locationCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Current Location *'),
                    validator: (v) => FormValidators.requiredField(v,
                        fieldName: 'Location'),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: deptCtrl,
                          decoration: const InputDecoration(
                              labelText: 'Assigned Department'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: staffCtrl,
                          decoration: const InputDecoration(
                              labelText: 'Responsible Staff'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: isSaving
                          ? null
                          : () async {
                              if (!formKey.currentState!.validate()) return;
                              setModalState(() => isSaving = true);
                              try {
                                final qty = int.parse(qtyCtrl.text.trim());
                                final model = InventoryAssetModel(
                                  id: existing?.id ?? '',
                                  assetId: assetIdCtrl.text.trim(),
                                  name: nameCtrl.text.trim(),
                                  category: category,
                                  quantity: existing?.quantity ?? qty,
                                  availableQuantity:
                                      existing?.availableQuantity ?? qty,
                                  issuedQuantity: existing?.issuedQuantity ?? 0,
                                  minThreshold:
                                      int.parse(thresholdCtrl.text.trim()),
                                  purchaseDate: dateCtrl.text.trim(),
                                  purchasePrice:
                                      double.parse(priceCtrl.text.trim()),
                                  supplier: supplierCtrl.text.trim(),
                                  location: locationCtrl.text.trim(),
                                  condition: condition,
                                  assignedDepartment: deptCtrl.text.trim(),
                                  responsibleStaff: staffCtrl.text.trim(),
                                  maintenanceHistory:
                                      existing?.maintenanceHistory ?? const [],
                                );
                                if (isEditing) {
                                  await InventoryRepository.updateAsset(model);
                                } else {
                                  await InventoryRepository.createAsset(model);
                                }
                                if (!mounted) return;
                                Navigator.pop(ctx);
                                ScaffoldMessenger.of(this.context).showSnackBar(
                                  SnackBar(
                                    content: Text(isEditing
                                        ? 'Asset updated.'
                                        : 'Asset added to inventory.'),
                                    backgroundColor: AppColors.successGreen,
                                  ),
                                );
                              } catch (e) {
                                if (!mounted) return;
                                ScaffoldMessenger.of(this.context).showSnackBar(
                                  SnackBar(
                                    content: Text(FirestoreErrorHandler
                                        .messageFromException(e)),
                                    backgroundColor: AppColors.primaryRed,
                                  ),
                                );
                              } finally {
                                if (context.mounted) {
                                  setModalState(() => isSaving = false);
                                }
                              }
                            },
                      child: isSaving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white),
                            )
                          : Text(isEditing ? 'Update Asset' : 'Save Asset'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openStockMovementDialog(InventoryAssetModel asset) async {
    final formKey = GlobalKey<FormState>();
    final qtyCtrl = TextEditingController(text: '1');
    final recipientCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    String moveType = 'received';
    bool isSaving = false;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDlgState) => AlertDialog(
          title: Text('Stock Movement: ${asset.name}'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Total: ${asset.quantity} • Available: ${asset.availableQuantity} • Issued: ${asset.issuedQuantity}',
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.secondaryText),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: moveType,
                    decoration:
                        const InputDecoration(labelText: 'Action Type *'),
                    items: const [
                      DropdownMenuItem(
                          value: 'received', child: Text('Stock Received (+Qty)')),
                      DropdownMenuItem(
                          value: 'issued', child: Text('Issue Stock (-Avail)')),
                      DropdownMenuItem(
                          value: 'returned', child: Text('Return Issued (+Avail)')),
                      DropdownMenuItem(
                          value: 'damaged', child: Text('Mark Damaged (-Avail)')),
                      DropdownMenuItem(
                          value: 'maintenance', child: Text('Send to Maintenance')),
                    ],
                    onChanged: (v) {
                      if (v != null) setDlgState(() => moveType = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: qtyCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Quantity *'),
                    validator: (v) => FormValidators.validateNumericRange(
                      v,
                      fieldName: 'Quantity',
                      min: 1,
                      allowDecimal: false,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: recipientCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Department / Staff Member'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: notesCtrl,
                    decoration: const InputDecoration(labelText: 'Notes'),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSaving ? null : () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: isSaving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setDlgState(() => isSaving = true);
                      try {
                        await InventoryRepository.recordStockMovement(
                          assetDocId: asset.id,
                          type: moveType,
                          quantity: int.parse(qtyCtrl.text.trim()),
                          recipientOrDept: recipientCtrl.text.trim(),
                          notes: notesCtrl.text.trim(),
                        );
                        if (!mounted) return;
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(this.context).showSnackBar(
                          const SnackBar(
                            content: Text('Stock updated atomically.'),
                            backgroundColor: AppColors.successGreen,
                          ),
                        );
                      } catch (e) {
                        if (!mounted) return;
                        ScaffoldMessenger.of(this.context).showSnackBar(
                          SnackBar(
                            content: Text(
                                FirestoreErrorHandler.messageFromException(e)),
                            backgroundColor: AppColors.primaryRed,
                          ),
                        );
                      } finally {
                        if (context.mounted) {
                          setDlgState(() => isSaving = false);
                        }
                      }
                    },
              child: const Text('Submit'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return RoleGuard(
      allowedRoles: const [PortalRole.admin, PortalRole.principal],
      child: ResponsivePortalScaffold(
        title: 'Inventory & School Assets',
        subtitle: 'Equipment, labs, furniture, sports & stock control',
        activeRoute: AppRoutes.adminInventory,
        floatingActionButton: _isAdmin
            ? FloatingActionButton.extended(
                backgroundColor: AppColors.primaryRed,
                foregroundColor: Colors.white,
                icon: const Icon(Icons.add_box_outlined),
                label: const Text('Add Asset'),
                onPressed: () => _openAssetForm(),
              )
            : null,
        bottomTabBar: TabBar(
          controller: _tabController,
          isScrollable: AppResponsive.isMobile(context),
          labelColor: AppResponsive.isDesktop(context)
              ? AppColors.primaryRed
              : Colors.white,
          unselectedLabelColor: AppResponsive.isDesktop(context)
              ? AppColors.secondaryText
              : Colors.white70,
          indicatorColor: AppResponsive.isDesktop(context)
              ? AppColors.primaryRed
              : Colors.white,
          tabs: const [
            Tab(text: 'Assets & Stock'),
            Tab(text: 'Movement History'),
          ],
        ),
        body: TabBarView(
          controller: _tabController,
          children: [
            _buildAssetsTab(),
            _buildTransactionsTab(),
          ],
        ),
      ),
    );
  }

  Widget _buildAssetsTab() {
    return Column(
      children: [
        Container(
          color: AppColors.cardWhite,
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              TextField(
                onChanged: (v) => setState(() => _searchQuery = v.trim()),
                decoration: const InputDecoration(
                  hintText: 'Search by item name, asset ID or location...',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _categoryFilter,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Category',
                        contentPadding:
                            EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      ),
                      items: ['All', ...InventoryAssetModel.categories]
                          .map((c) => DropdownMenuItem(
                              value: c,
                              child: Text(c,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12))))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _categoryFilter = v);
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _statusFilter,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Stock Status',
                        contentPadding:
                            EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      ),
                      items: [
                        'All',
                        'In Stock',
                        'Low Stock',
                        'Out of Stock',
                        'Maintenance',
                        'Damaged'
                      ]
                          .map((s) => DropdownMenuItem(
                              value: s,
                              child: Text(s,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12))))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _statusFilter = v);
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: StreamBuilder<List<InventoryAssetModel>>(
            stream: InventoryRepository.watchAssets(category: _categoryFilter),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return ErrorStateView(error: snapshot.error!);
              }
              final all = snapshot.data ?? const [];
              final q = _searchQuery.toLowerCase();
              final filtered = all.where((item) {
                final mStatus = _statusFilter == 'All' ||
                    (_statusFilter == 'Damaged'
                        ? item.condition == 'Damaged'
                        : item.computedStockStatus == _statusFilter);
                final mSearch = q.isEmpty ||
                    item.name.toLowerCase().contains(q) ||
                    item.assetId.toLowerCase().contains(q) ||
                    item.location.toLowerCase().contains(q);
                return mStatus && mSearch;
              }).toList();

              if (all.isEmpty && _categoryFilter == 'All') {
                return EmptyStateView(
                  icon: Icons.inventory_2_outlined,
                  title: 'No Inventory Items Yet',
                  message:
                      'Add computers, lab gear, furniture, sports items, or stationery to track stock.',
                  actionLabel: _isAdmin ? 'Add First Asset' : null,
                  onAction: _isAdmin ? () => _openAssetForm() : null,
                );
              }
              if (filtered.isEmpty) {
                return const EmptyStateView(
                  icon: Icons.search_off_rounded,
                  title: 'No Matching Assets',
                  message: 'No assets match your current search or filters.',
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 84),
                itemCount: filtered.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final item = filtered[index];
                  final st = item.computedStockStatus;
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${item.name} (${item.assetId})',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w800, fontSize: 14),
                                ),
                              ),
                              Chip(
                                label: Text(st,
                                    style: const TextStyle(fontSize: 10)),
                              ),
                            ],
                          ),
                          Text(
                            '${item.category} • ${item.location} • Condition: ${item.condition}',
                            style: const TextStyle(
                                fontSize: 12, color: AppColors.secondaryText),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Total: ${item.quantity} • Avail: ${item.availableQuantity} • Issued: ${item.issuedQuantity} • Value: ${AppFormatters.pkr(item.totalValue)}',
                            style: const TextStyle(
                                fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                          if (_isAdmin) ...[
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                TextButton(
                                  onPressed: () => _openAssetForm(item),
                                  child: const Text('Edit'),
                                ),
                                TextButton(
                                  onPressed: () async {
                                    final ok = await showConfirmDeleteDialog(
                                      context,
                                      title: 'Delete Asset',
                                      message:
                                          'Delete ${item.name} (${item.assetId})?',
                                    );
                                    if (ok) {
                                      await InventoryRepository.deleteAsset(
                                          item);
                                    }
                                  },
                                  child: const Text('Delete',
                                      style: TextStyle(
                                          color: AppColors.primaryRed)),
                                ),
                                const SizedBox(width: 6),
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.darkNavy,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 8),
                                  ),
                                  onPressed: () =>
                                      _openStockMovementDialog(item),
                                  child: const Text('Stock +/-',
                                      style: TextStyle(fontSize: 12)),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildTransactionsTab() {
    return StreamBuilder<List<StockTransactionModel>>(
      stream: InventoryRepository.watchTransactions(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return ErrorStateView(error: snapshot.error!);
        }
        final list = snapshot.data ?? const [];
        if (list.isEmpty) {
          return const EmptyStateView(
            icon: Icons.swap_vert_rounded,
            title: 'No Stock Movements Yet',
            message:
                'Stock received, issued, returned, and maintenance logs will appear here.',
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(14),
          itemCount: list.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final tx = list[index];
            return Card(
              child: ListTile(
                title: Text(
                  '${tx.assetName} • ${tx.type.toUpperCase()} (${tx.quantity})',
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 13.5),
                ),
                subtitle: Text(
                  'Avail: ${tx.previousAvailable} → ${tx.newAvailable} • ${tx.recipientOrDept}\n${AppFormatters.formatDateTime(tx.createdAt)}',
                  style: const TextStyle(fontSize: 11.5),
                ),
                isThreeLine: true,
              ),
            );
          },
        );
      },
    );
  }
}
