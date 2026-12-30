import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';

class InventoryAssetModel {
  final String id;
  final String assetId;
  final String name;
  final String category;
  final int quantity;
  final int availableQuantity;
  final int issuedQuantity;
  final int minThreshold;
  final String purchaseDate;
  final double purchasePrice;
  final String supplier;
  final String location;
  final String condition; // 'New', 'Good', 'Fair', 'Damaged', 'Under Maintenance'
  final String assignedDepartment;
  final String responsibleStaff;
  final String stockStatus; // 'In Stock', 'Low Stock', 'Out of Stock', 'Maintenance'
  final List<String> maintenanceHistory;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const InventoryAssetModel({
    required this.id,
    required this.assetId,
    required this.name,
    required this.category,
    required this.quantity,
    required this.availableQuantity,
    this.issuedQuantity = 0,
    this.minThreshold = 3,
    required this.purchaseDate,
    required this.purchasePrice,
    this.supplier = '',
    required this.location,
    this.condition = 'Good',
    this.assignedDepartment = 'General',
    this.responsibleStaff = '',
    this.stockStatus = 'In Stock',
    this.maintenanceHistory = const [],
    this.createdAt,
    this.updatedAt,
  });

  static const List<String> categories = [
    'Computers',
    'Laptops',
    'Projectors',
    'Printers',
    'Laboratory Equipment',
    'Science Equipment',
    'Furniture',
    'Classroom Equipment',
    'Sports Equipment',
    'Stationery',
    'School Machinery',
    'Textbooks',
    'Other School Assets',
  ];

  static const List<String> conditions = [
    'New',
    'Good',
    'Fair',
    'Damaged',
    'Under Maintenance',
  ];

  double get totalValue => quantity * purchasePrice;

  String get computedStockStatus {
    if (condition == 'Under Maintenance') return 'Maintenance';
    if (availableQuantity <= 0) return 'Out of Stock';
    if (availableQuantity <= minThreshold) return 'Low Stock';
    return 'In Stock';
  }

  factory InventoryAssetModel.fromMap(Map<String, dynamic> map, {String? id}) {
    final qty = (map['quantity'] as num?)?.toInt() ?? 0;
    final avail = (map['availableQuantity'] as num?)?.toInt() ?? qty;
    final issued = (map['issuedQuantity'] as num?)?.toInt() ?? (qty - avail).clamp(0, qty);
    return InventoryAssetModel(
      id: id ?? (map['id'] as String? ?? ''),
      assetId: (map['assetId'] as String? ?? '').trim(),
      name: (map['name'] as String? ?? '').trim(),
      category: map['category'] as String? ?? 'Other School Assets',
      quantity: qty,
      availableQuantity: avail,
      issuedQuantity: issued,
      minThreshold: (map['minThreshold'] as num?)?.toInt() ?? 3,
      purchaseDate: map['purchaseDate'] as String? ?? '',
      purchasePrice: (map['purchasePrice'] as num?)?.toDouble() ?? 0.0,
      supplier: map['supplier'] as String? ?? '',
      location: map['location'] as String? ?? '',
      condition: map['condition'] as String? ?? 'Good',
      assignedDepartment: map['assignedDepartment'] as String? ?? 'General',
      responsibleStaff: map['responsibleStaff'] as String? ?? '',
      stockStatus: map['stockStatus'] as String? ?? 'In Stock',
      maintenanceHistory: List<String>.from(map['maintenanceHistory'] ?? const []),
      createdAt: AppFormatters.parseDate(map['createdAt']),
      updatedAt: AppFormatters.parseDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap({bool isNew = false}) {
    return {
      'assetId': assetId.trim().toUpperCase(),
      'name': name.trim(),
      'category': category,
      'quantity': quantity,
      'availableQuantity': availableQuantity,
      'issuedQuantity': issuedQuantity,
      'minThreshold': minThreshold,
      'purchaseDate': purchaseDate.trim(),
      'purchasePrice': purchasePrice,
      'supplier': supplier.trim(),
      'location': location.trim(),
      'condition': condition,
      'assignedDepartment': assignedDepartment.trim(),
      'responsibleStaff': responsibleStaff.trim(),
      'stockStatus': computedStockStatus,
      'maintenanceHistory': maintenanceHistory,
      if (isNew) 'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}

class StockTransactionModel {
  final String id;
  final String assetDocId;
  final String assetId;
  final String assetName;
  final String type; // 'received', 'issued', 'returned', 'damaged', 'maintenance'
  final int quantity;
  final int previousAvailable;
  final int newAvailable;
  final String recipientOrDept;
  final String notes;
  final String recordedByUid;
  final DateTime? createdAt;

  const StockTransactionModel({
    required this.id,
    required this.assetDocId,
    required this.assetId,
    required this.assetName,
    required this.type,
    required this.quantity,
    required this.previousAvailable,
    required this.newAvailable,
    this.recipientOrDept = '',
    this.notes = '',
    this.recordedByUid = '',
    this.createdAt,
  });

  factory StockTransactionModel.fromMap(Map<String, dynamic> map, {String? id}) {
    return StockTransactionModel(
      id: id ?? (map['id'] as String? ?? ''),
      assetDocId: map['assetDocId'] as String? ?? '',
      assetId: map['assetId'] as String? ?? '',
      assetName: map['assetName'] as String? ?? '',
      type: map['type'] as String? ?? 'received',
      quantity: (map['quantity'] as num?)?.toInt() ?? 0,
      previousAvailable: (map['previousAvailable'] as num?)?.toInt() ?? 0,
      newAvailable: (map['newAvailable'] as num?)?.toInt() ?? 0,
      recipientOrDept: map['recipientOrDept'] as String? ?? '',
      notes: map['notes'] as String? ?? '',
      recordedByUid: map['recordedByUid'] as String? ?? '',
      createdAt: AppFormatters.parseDate(map['createdAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'assetDocId': assetDocId,
      'assetId': assetId,
      'assetName': assetName,
      'type': type,
      'quantity': quantity,
      'previousAvailable': previousAvailable,
      'newAvailable': newAvailable,
      'recipientOrDept': recipientOrDept.trim(),
      'notes': notes.trim(),
      'recordedByUid': recordedByUid,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }
}
