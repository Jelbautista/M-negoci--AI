import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart';

import '../core/ids.dart';
import '../core/money.dart';
import 'db/database.dart';

/// Producto tal como lo usa la pantalla de venta (variante por defecto).
class ProductView {
  const ProductView({
    required this.id,
    required this.variantId,
    required this.name,
    required this.price,
    required this.tracksStock,
    required this.isFavorite,
    required this.igvAffectationCode,
    required this.confirmed,
    this.stock,
  });

  final String id;
  final String variantId;
  final String name;
  final Decimal price;
  final Decimal? stock;
  final bool tracksStock;
  final bool isFavorite;
  final String igvAffectationCode;
  final bool confirmed; // ya lo aceptó el servidor

  bool get lowStock => tracksStock && stock != null && stock! <= Decimal.zero;
}

class CatalogException implements Exception {
  CatalogException(this.message);
  final String message;
}

class CatalogRepository {
  CatalogRepository(this.db);

  final AppDatabase db;

  /// Alta rápida (US-D-01): nombre + precio; stock inicial y favorito opcionales.
  /// Escribe el producto localmente y encola `product.upsert` en la MISMA transacción.
  Future<ProductView> createProduct({
    required String name,
    required String price,
    String? initialStock,
    bool favorite = true,
    bool tracksStock = true,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) throw CatalogException('Escribe el nombre del producto.');
    final Decimal salePrice;
    final Decimal? stock;
    try {
      salePrice = parseUnitPrice(price.replaceAll(',', '.'));
      stock = (initialStock == null || initialStock.trim().isEmpty)
          ? null
          : parseQuantity(initialStock.replaceAll(',', '.'));
    } on MoneyError {
      throw CatalogException('Revisa el precio o la cantidad (usa números, por ejemplo 2.50).');
    }
    if (salePrice < Decimal.zero) throw CatalogException('El precio no puede ser negativo.');

    final productId = newId();
    final variantId = newId();
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    final payload = <String, dynamic>{
      'product': {'id': productId, 'name': trimmed, 'is_favorite': favorite, 'tracks_stock': tracksStock},
      'variants': [
        {'id': variantId, 'sale_price': salePrice.toString(), 'is_default': true},
      ],
      if (stock != null && stock != Decimal.zero && tracksStock) 'initial_stock': stock.toString(),
    };
    await db.writeWithOp(
      opType: 'product.upsert',
      entityType: 'product',
      entityId: productId,
      payload: payload,
      write: () async {
        await db
            .into(db.localProducts)
            .insert(
              LocalProductsCompanion.insert(
                id: productId,
                name: trimmed,
                isFavorite: Value(favorite),
                tracksStock: Value(tracksStock),
                updatedAt: now,
              ),
            );
        await db
            .into(db.localVariants)
            .insert(
              LocalVariantsCompanion.insert(
                id: variantId,
                productId: productId,
                salePrice: salePrice.toString(),
                isDefault: const Value(true),
              ),
            );
        if (tracksStock) {
          await db
              .into(db.localStock)
              .insertOnConflictUpdate(
                LocalStockCompanion.insert(
                  variantId: variantId,
                  quantity: (stock ?? Decimal.zero).toString(),
                  updatedAt: now,
                ),
              );
        }
      },
    );
    return ProductView(
      id: productId,
      variantId: variantId,
      name: trimmed,
      price: salePrice,
      stock: tracksStock ? (stock ?? Decimal.zero) : null,
      tracksStock: tracksStock,
      isFavorite: favorite,
      igvAffectationCode: '10',
      confirmed: false,
    );
  }

  /// Productos activos con su variante por defecto y stock. Favoritos primero.
  Future<List<ProductView>> products({String query = ''}) async {
    final q = db.select(db.localProducts).join([
      innerJoin(
        db.localVariants,
        db.localVariants.productId.equalsExp(db.localProducts.id) & db.localVariants.isDefault.equals(true),
      ),
      leftOuterJoin(db.localStock, db.localStock.variantId.equalsExp(db.localVariants.id)),
    ])..where(db.localProducts.archived.equals(false));
    if (query.trim().isNotEmpty) {
      q.where(db.localProducts.name.lower().like('%${query.trim().toLowerCase()}%'));
    }
    q.orderBy([OrderingTerm.desc(db.localProducts.isFavorite), OrderingTerm.asc(db.localProducts.name)]);
    final rows = await q.get();
    return [
      for (final r in rows)
        ProductView(
          id: r.readTable(db.localProducts).id,
          variantId: r.readTable(db.localVariants).id,
          name: r.readTable(db.localProducts).name,
          price: Decimal.parse(r.readTable(db.localVariants).salePrice),
          stock: r.readTableOrNull(db.localStock) == null
              ? null
              : Decimal.parse(r.readTable(db.localStock).quantity),
          tracksStock: r.readTable(db.localProducts).tracksStock,
          isFavorite: r.readTable(db.localProducts).isFavorite,
          igvAffectationCode: r.readTable(db.localProducts).igvAffectationCode,
          confirmed: r.readTable(db.localProducts).version > 0,
        ),
    ];
  }

  /// Aplica un producto recibido del servidor (pull). El servidor es la autoridad del catálogo.
  Future<void> applyServerProduct(Map<String, dynamic> data) async {
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    await db.transaction(() async {
      await db
          .into(db.localProducts)
          .insertOnConflictUpdate(
            LocalProductsCompanion.insert(
              id: data['id'] as String,
              name: data['name'] as String,
              tracksStock: Value(data['tracks_stock'] as bool),
              isFavorite: Value(data['is_favorite'] as bool),
              igvAffectationCode: Value(data['igv_affectation_code'] as String),
              version: Value(data['version'] as int),
              archived: Value(data['archived'] as bool),
              updatedAt: now,
            ),
          );
      for (final v in (data['variants'] as List<dynamic>).cast<Map<String, dynamic>>()) {
        await db
            .into(db.localVariants)
            .insertOnConflictUpdate(
              LocalVariantsCompanion.insert(
                id: v['id'] as String,
                productId: data['id'] as String,
                name: Value(v['name'] as String?),
                barcode: Value(v['barcode'] as String?),
                salePrice: v['sale_price'] as String,
                isDefault: Value(v['is_default'] as bool),
              ),
            );
      }
    });
  }

  /// Stock consolidado del servidor (todas las ventas de todos los celulares ya aplicadas).
  Future<void> applyServerStock(String variantId, String quantity) async {
    await db
        .into(db.localStock)
        .insertOnConflictUpdate(
          LocalStockCompanion.insert(
            variantId: variantId,
            quantity: quantity,
            updatedAt: DateTime.now().toUtc().millisecondsSinceEpoch,
          ),
        );
  }
}
