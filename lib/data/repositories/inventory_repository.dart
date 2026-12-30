import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crawford_school_app/core/services/firebase_initializer.dart';
import 'package:crawford_school_app/data/models/inventory_model.dart';
import 'package:crawford_school_app/core/services/session_controller.dart';
import 'package:crawford_school_app/data/repositories/audit_log_repository.dart';

class InventoryRepository {
  InventoryRepository._();

  static FirebaseFirestore get _db => FirebaseInitializer.firestore;
  static CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('inventory');
  static CollectionReference<Map<String, dynamic>> get _txCol =>
      _db.collection('inventoryTransactions');

  static Stream<List<InventoryAssetModel>> watchAssets({String? category}) {
    return _col.snapshots().map((snap) {
      final list = snap.docs
          .map((d) => InventoryAssetModel.fromMap(d.data(), id: d.id))
          .where((item) =>
              category == null || category == 'All' || item.category == category)
          .toList();
      list.sort((a, b) =>
          (b.createdAt ?? DateTime.now()).compareTo(a.createdAt ?? DateTime.now()));
      return list;
    });
  }

  static Stream<List<StockTransactionModel>> watchTransactions({
    String? assetDocId,
  }) {
    Query<Map<String, dynamic>> q = _txCol;
    if (assetDocId != null && assetDocId.isNotEmpty) {
      q = q.where('assetDocId', isEqualTo: assetDocId);
    }
    return q.snapshots().map((snap) {
      final list = snap.docs
          .map((d) => StockTransactionModel.fromMap(d.data(), id: d.id))
          .toList();
      list.sort((a, b) =>
          (b.createdAt ?? DateTime.now()).compareTo(a.createdAt ?? DateTime.now()));
      return list.take(50).toList();
    });
  }

  static Future<void> _validateDuplicateAssetId(
    String assetId, {
    String? excludeDocId,
  }) async {
    final upper = assetId.trim().toUpperCase();
    final q = await _col.where('assetId', isEqualTo: upper).get();
    for (final doc in q.docs) {
      if (doc.id != excludeDocId) {
        throw Exception('Duplicate Asset ID "$upper" already exists.');
      }
    }
  }

  static Future<String> createAsset(InventoryAssetModel asset) async {
    await FirebaseInitializer.ensureInitialized();
    await _validateDuplicateAssetId(asset.assetId);
    final ref = await _col.add(asset.toMap(isNew: true));
    await AuditLogRepository.log(
      action: 'CREATE_ASSET',
      module: 'Inventory',
      details:
          'Added asset ${asset.name} (${asset.assetId}) qty ${asset.quantity}',
    );
    return ref.id;
  }

  static Future<void> updateAsset(InventoryAssetModel asset) async {
    await FirebaseInitializer.ensureInitialized();
    await _validateDuplicateAssetId(asset.assetId, excludeDocId: asset.id);
    await _col.doc(asset.id).update(asset.toMap(isNew: false));
    await AuditLogRepository.log(
      action: 'UPDATE_ASSET',
      module: 'Inventory',
      details: 'Updated asset ${asset.name} (${asset.assetId})',
    );
  }

  static Future<void> deleteAsset(InventoryAssetModel asset) async {
    await FirebaseInitializer.ensureInitialized();
    await _col.doc(asset.id).delete();
    await AuditLogRepository.log(
      action: 'DELETE_ASSET',
      module: 'Inventory',
      details: 'Deleted asset ${asset.name} (${asset.assetId})',
    );
  }

  static Future<void> recordStockMovement({
    required String assetDocId,
    required String type,
    required int quantity,
    required String recipientOrDept,
    String notes = '',
  }) async {
    await FirebaseInitializer.ensureInitialized();
    if (quantity <= 0) {
      throw Exception('Transaction quantity must be greater than 0.');
    }

    final actorUid = SessionController.instance.user?.uid ?? '';
    final assetRef = _col.doc(assetDocId);
    final txRef = _txCol.doc();

    await _db.runTransaction((tx) async {
      final snap = await tx.get(assetRef);
      if (!snap.exists || snap.data() == null) {
        throw Exception('Inventory asset not found.');
      }
      final current =
          InventoryAssetModel.fromMap(snap.data()!, id: snap.id);

      int newTotal = current.quantity;
      int newAvail = current.availableQuantity;
      int newIssued = current.issuedQuantity;
      String newCondition = current.condition;
      final List<String> newHistory = List.from(current.maintenanceHistory);

      switch (type) {
        case 'received':
          newTotal += quantity;
          newAvail += quantity;
          break;
        case 'issued':
          if (quantity > current.availableQuantity) {
            throw Exception(
              'Insufficient available stock (${current.availableQuantity} available).',
            );
          }
          newAvail -= quantity;
          newIssued += quantity;
          break;
        case 'returned':
          if (quantity > current.issuedQuantity) {
            throw Exception(
              'Cannot return more than issued (${current.issuedQuantity} issued).',
            );
          }
          newAvail += quantity;
          newIssued -= quantity;
          break;
        case 'damaged':
          if (quantity > current.availableQuantity) {
            throw Exception(
              'Damaged count exceeds available units (${current.availableQuantity}).',
            );
          }
          newAvail -= quantity;
          newCondition = 'Damaged';
          newHistory.add(
            '${DateTime.now().toIso8601String().split("T").first}: $quantity marked damaged ($notes)',
          );
          break;
        case 'maintenance':
          newCondition = 'Under Maintenance';
          newHistory.add(
            '${DateTime.now().toIso8601String().split("T").first}: Maintenance logged ($notes)',
          );
          break;
        default:
          throw Exception('Unsupported stock movement type: $type');
      }

      final updated = InventoryAssetModel(
        id: current.id,
        assetId: current.assetId,
        name: current.name,
        category: current.category,
        quantity: newTotal,
        availableQuantity: newAvail,
        issuedQuantity: newIssued,
        minThreshold: current.minThreshold,
        purchaseDate: current.purchaseDate,
        purchasePrice: current.purchasePrice,
        supplier: current.supplier,
        location: current.location,
        condition: newCondition,
        assignedDepartment: current.assignedDepartment,
        responsibleStaff: current.responsibleStaff,
        maintenanceHistory: newHistory,
      );

      tx.update(assetRef, {
        'quantity': newTotal,
        'availableQuantity': newAvail,
        'issuedQuantity': newIssued,
        'condition': newCondition,
        'stockStatus': updated.computedStockStatus,
        'maintenanceHistory': newHistory,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      tx.set(
        txRef,
        StockTransactionModel(
          id: txRef.id,
          assetDocId: current.id,
          assetId: current.assetId,
          assetName: current.name,
          type: type,
          quantity: quantity,
          previousAvailable: current.availableQuantity,
          newAvailable: newAvail,
          recipientOrDept: recipientOrDept,
          notes: notes,
          recordedByUid: actorUid,
        ).toMap(),
      );
    });

    await AuditLogRepository.log(
      action: 'STOCK_${type.toUpperCase()}',
      module: 'Inventory',
      details: 'Stock $type ($quantity units) on asset $assetDocId',
    );
  }
}
