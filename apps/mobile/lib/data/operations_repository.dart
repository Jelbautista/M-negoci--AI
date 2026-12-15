import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart';

import '../core/ids.dart';
import '../core/money.dart';
import 'db/database.dart';
import 'sales_repository.dart';

/// Error de un caso de uso, con un mensaje listo para mostrar.
class OperationException implements Exception {
  OperationException(this.message);
  final String message;

  @override
  String toString() => message;
}

Decimal _money(String raw, {bool allowZero = false}) {
  final Decimal value;
  try {
    value = parseMoney(raw.trim().replaceAll(',', '.'));
  } on MoneyError {
    throw OperationException('Revisa el monto (usa números, por ejemplo 12.50).');
  }
  if (value < Decimal.zero || (!allowZero && value == Decimal.zero)) {
    throw OperationException('El monto debe ser mayor que cero.');
  }
  return value;
}

Decimal _quantity(String raw, {bool allowZero = false}) {
  final Decimal value;
  try {
    value = parseQuantity(raw.trim().replaceAll(',', '.'));
  } on MoneyError {
    throw OperationException('Revisa la cantidad (usa números, por ejemplo 12 o 1.5).');
  }
  if (value < Decimal.zero || (!allowZero && value == Decimal.zero)) {
    throw OperationException('La cantidad debe ser mayor que cero.');
  }
  return value;
}

int _now() => DateTime.now().toUtc().millisecondsSinceEpoch;

// ---------------------------------------------------------------------------------- clientes/fiado

class CustomerRepository {
  CustomerRepository(this.db);

  final AppDatabase db;

  /// Cliente con nombre (lo mínimo para fiar). DNI de 8 o RUC de 11 dígitos, opcional.
  Future<LocalCustomer> createCustomer({required String name, String? docNumber, String? phone}) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) throw OperationException('Escribe el nombre del cliente.');
    final doc = docNumber?.trim() ?? '';
    final docType = switch (doc.length) {
      0 => 'NONE',
      8 => 'DNI',
      11 => 'RUC',
      _ => throw OperationException('El DNI tiene 8 dígitos y el RUC 11.'),
    };
    if (doc.isNotEmpty && !RegExp(r'^[0-9]+$').hasMatch(doc)) {
      throw OperationException('El documento solo lleva números.');
    }
    final id = newId();
    final tel = phone?.trim() ?? '';
    await db.writeWithOp(
      opType: 'customer.upsert',
      entityType: 'customer',
      entityId: id,
      payload: {
        'id': id,
        'name': trimmed,
        'doc_type': docType,
        if (doc.isNotEmpty) 'doc_number': doc,
        if (tel.isNotEmpty) 'phone': tel,
      },
      write: () => db
          .into(db.localCustomers)
          .insert(
            LocalCustomersCompanion.insert(
              id: id,
              name: trimmed,
              docType: Value(docType),
              docNumber: Value(doc.isEmpty ? null : doc),
              phone: Value(tel.isEmpty ? null : tel),
              updatedAt: _now(),
            ),
          ),
    );
    return (db.select(db.localCustomers)..where((c) => c.id.equals(id))).getSingle();
  }

  Future<List<LocalCustomer>> customers({String query = ''}) {
    final q = db.select(db.localCustomers)..orderBy([(c) => OrderingTerm.asc(c.name)]);
    if (query.trim().isNotEmpty) q.where((c) => c.name.lower().like('%${query.trim().toLowerCase()}%'));
    return q.get();
  }

  /// Clientes que deben (US-I-02), el que más debe primero.
  Future<List<LocalCustomer>> debtors() async {
    final all = await db.select(db.localCustomers).get();
    final owing = all.where((c) => Decimal.parse(c.balance) > Decimal.zero).toList()
      ..sort((a, b) => Decimal.parse(b.balance).compareTo(Decimal.parse(a.balance)));
    return owing;
  }

  /// Abono a la cuenta (US-I-02). El servidor vuelve a verificar que no supere lo que debe.
  Future<void> recordPayment({
    required String customerId,
    required String amount,
    String method = 'cash',
  }) async {
    final value = _money(amount);
    if (!paymentMethods.contains(method)) throw OperationException('Método de pago desconocido.');
    final c = await (db.select(db.localCustomers)..where((c) => c.id.equals(customerId))).getSingleOrNull();
    if (c == null) throw OperationException('No encontramos a ese cliente.');
    final balance = Decimal.parse(c.balance);
    if (value > balance) {
      throw OperationException('Debe S/ ${formatMoney(balance)}. El abono no puede ser mayor.');
    }
    final id = newId();
    await db.writeWithOp(
      opType: 'payment.record',
      entityType: 'payment',
      entityId: id,
      payload: {'id': id, 'customer_id': customerId, 'method': method, 'amount': formatMoney(value)},
      write: () async {
        await db
            .into(db.localAccountPayments)
            .insert(
              LocalAccountPaymentsCompanion.insert(
                id: id,
                customerId: customerId,
                method: method,
                amount: formatMoney(value),
                occurredAt: _now(),
              ),
            );
        await addCustomerBalance(db, customerId, -value);
      },
    );
  }

  /// El servidor rechazó el abono (por ejemplo, otro celular ya cobró esa deuda): se deshace aquí.
  Future<void> revertPayment(String paymentId) async {
    final p = await (db.select(
      db.localAccountPayments,
    )..where((p) => p.id.equals(paymentId) & p.status.equals('confirmed'))).getSingleOrNull();
    if (p == null) return;
    await db.transaction(() async {
      await (db.update(db.localAccountPayments)..where((x) => x.id.equals(paymentId))).write(
        const LocalAccountPaymentsCompanion(status: Value('rejected')),
      );
      await addCustomerBalance(db, p.customerId, Decimal.parse(p.amount));
    });
  }

  /// Cliente y saldo consolidados del servidor (incluye ventas y abonos de todos los celulares).
  Future<void> applyServerCustomer(Map<String, dynamic> data) => db
      .into(db.localCustomers)
      .insertOnConflictUpdate(
        LocalCustomersCompanion.insert(
          id: data['id'] as String,
          name: data['name'] as String,
          docType: Value(data['doc_type'] as String),
          docNumber: Value(data['doc_number'] as String?),
          phone: Value(data['phone'] as String?),
          balance: Value(data['balance'] as String),
          confirmed: const Value(true),
          updatedAt: _now(),
        ),
      );
}

// ------------------------------------------------------------------------------- compras y conteo

class PurchaseLine {
  const PurchaseLine({required this.variantId, required this.quantity, required this.lineTotal});

  final String variantId;
  final String quantity; // tal como lo escribió la persona
  final String lineTotal; // cuánto pagó por esa línea
}

class StockRepository {
  StockRepository(this.db);

  final AppDatabase db;

  /// "Llegó mercadería" (US-E-01): sube el stock y registra cuánto costó. El costo promedio lo
  /// calcula el servidor (no hay costo en el celular).
  Future<void> receivePurchase(
    List<PurchaseLine> lines, {
    bool paid = true,
    String paymentMethod = 'cash',
    DateTime? at,
  }) async {
    if (lines.isEmpty) throw OperationException('Agrega al menos un producto.');
    if (paid && !paymentMethods.contains(paymentMethod)) {
      throw OperationException('Método de pago desconocido.');
    }
    final parsed = [for (final l in lines) (l.variantId, _quantity(l.quantity), _money(l.lineTotal))];
    final total = parsed.fold(Decimal.zero, (a, l) => a + l.$3);
    final id = newId();
    final when = (at ?? DateTime.now());
    final date =
        '${when.year.toString().padLeft(4, '0')}-${when.month.toString().padLeft(2, '0')}-'
        '${when.day.toString().padLeft(2, '0')}';
    await db.writeWithOp(
      opType: 'purchase.receive',
      entityType: 'purchase',
      entityId: id,
      occurredAt: when,
      payload: {
        'id': id,
        'purchase_date': date,
        'payment_status': paid ? 'paid' : 'pending',
        if (paid) 'payment_method': paymentMethod,
        'items': [
          for (final (variantId, qty, lineTotal) in parsed)
            {
              'id': newId(),
              'variant_id': variantId,
              'quantity': qty.toString(),
              'line_total': formatMoney(lineTotal),
            },
        ],
        'total': formatMoney(total),
      },
      write: () async {
        await db
            .into(db.localPurchases)
            .insert(
              LocalPurchasesCompanion.insert(
                id: id,
                occurredAt: when.toUtc().millisecondsSinceEpoch,
                total: formatMoney(total),
                paymentStatus: paid ? 'paid' : 'pending',
                paymentMethod: Value(paid ? paymentMethod : null),
              ),
            );
        for (final (variantId, qty, _) in parsed) {
          await addLocalStock(db, variantId, qty);
        }
      },
    );
  }

  /// Conteo físico (US-F-04): "conté X ahora". El servidor calcula la diferencia contra lo que había
  /// a esa hora (así una venta de otro celular hecha después del conteo no se pierde).
  Future<void> count(String variantId, String counted, {DateTime? at}) async {
    final value = _quantity(counted, allowZero: true);
    final id = newId();
    final when = (at ?? DateTime.now()).toUtc();
    await db.writeWithOp(
      opType: 'inventory.count',
      entityType: 'inventory_movement',
      entityId: id,
      occurredAt: when,
      payload: {
        'id': id,
        'variant_id': variantId,
        'counted': value.toString(),
        'counted_at': when.toIso8601String(),
      },
      write: () => db
          .into(db.localStock)
          .insertOnConflictUpdate(
            LocalStockCompanion.insert(
              variantId: variantId,
              quantity: value.toString(),
              updatedAt: when.millisecondsSinceEpoch,
            ),
          ),
    );
  }
}

// ------------------------------------------------------------------------------------ caja/gastos

const expenseCategories = {
  'rent': 'Alquiler',
  'utilities': 'Luz, agua, internet',
  'supplies': 'Insumos y bolsas',
  'transport': 'Movilidad',
  'wages': 'Sueldos',
  'taxes': 'Impuestos',
  'maintenance': 'Arreglos',
  'other': 'Otro',
};

class CashSummary {
  const CashSummary({required this.session, required this.expected});

  final LocalCashSession session;
  final Decimal expected; // estimado en este celular; el servidor da la cifra oficial al cerrar
}

class CashRepository {
  CashRepository(this.db);

  final AppDatabase db;

  Future<LocalCashSession?> currentCash() =>
      (db.select(db.localCashSessions)
            ..where((c) => c.status.equals('open') & c.fromThisDevice.equals(true))
            ..orderBy([(c) => OrderingTerm.desc(c.openedAt)])
            ..limit(1))
          .getSingleOrNull();

  Future<LocalCashSession?> lastClosed() =>
      (db.select(db.localCashSessions)
            ..where((c) => c.status.equals('closed') & c.fromThisDevice.equals(true))
            ..orderBy([(c) => OrderingTerm.desc(c.closedAt)])
            ..limit(1))
          .getSingleOrNull();

  /// Abrir caja (US-K-01) con el sencillo con el que empieza el día.
  Future<LocalCashSession> openCash(String openingAmount, {DateTime? at}) async {
    final amount = _money(openingAmount, allowZero: true);
    if (await currentCash() != null) throw OperationException('La caja ya está abierta.');
    final id = newId();
    final when = (at ?? DateTime.now()).toUtc();
    await db.writeWithOp(
      opType: 'cash.open',
      entityType: 'cash_session',
      entityId: id,
      occurredAt: when,
      payload: {'id': id, 'opening_amount': formatMoney(amount)},
      write: () => db
          .into(db.localCashSessions)
          .insert(
            LocalCashSessionsCompanion.insert(
              id: id,
              openedAt: when.millisecondsSinceEpoch,
              openingAmount: formatMoney(amount),
            ),
          ),
    );
    return (await currentCash())!;
  }

  /// Efectivo que debería haber: fondo + cobros en efectivo − gastos y compras pagados en efectivo,
  /// todo desde que se abrió la caja en este celular (mismas reglas que el servidor, US-K-02).
  Future<Decimal> expectedCash(LocalCashSession cash, {DateTime? until}) async {
    final from = cash.openedAt;
    final to = (until ?? DateTime.now()).toUtc().millisecondsSinceEpoch;
    var total = Decimal.parse(cash.openingAmount);
    final salePayments =
        await (db.select(db.localPayments).join([
              innerJoin(db.localSales, db.localSales.id.equalsExp(db.localPayments.saleId)),
            ])..where(
              db.localPayments.method.equals('cash') &
                  db.localSales.fromThisDevice.equals(true) &
                  db.localSales.status.equals(SaleStatus.completed) &
                  db.localSales.occurredAt.isBetweenValues(from, to),
            ))
            .get();
    for (final r in salePayments) {
      total += Decimal.parse(r.readTable(db.localPayments).amount);
    }
    final abonos =
        await (db.select(db.localAccountPayments)..where(
              (p) =>
                  p.method.equals('cash') &
                  p.status.equals('confirmed') &
                  p.occurredAt.isBetweenValues(from, to),
            ))
            .get();
    for (final p in abonos) {
      total += Decimal.parse(p.amount);
    }
    final expenses =
        await (db.select(db.localExpenses)..where(
              (e) =>
                  e.paymentMethod.equals('cash') &
                  e.status.equals('recorded') &
                  e.occurredAt.isBetweenValues(from, to),
            ))
            .get();
    for (final e in expenses) {
      total -= Decimal.parse(e.amount);
    }
    final purchases =
        await (db.select(db.localPurchases)..where(
              (p) =>
                  p.paymentStatus.equals('paid') &
                  p.paymentMethod.equals('cash') &
                  p.status.equals('received') &
                  p.occurredAt.isBetweenValues(from, to),
            ))
            .get();
    for (final p in purchases) {
      total -= Decimal.parse(p.total);
    }
    return total;
  }

  Future<CashSummary?> summary() async {
    final cash = await currentCash();
    if (cash == null) return null;
    return CashSummary(session: cash, expected: await expectedCash(cash));
  }

  /// Cerrar caja (US-K-02): la persona cuenta el efectivo; se guarda lo esperado y la diferencia.
  Future<({Decimal expected, Decimal difference})> closeCash(String countedCash, {DateTime? at}) async {
    final counted = _money(countedCash, allowZero: true);
    final cash = await currentCash();
    if (cash == null) throw OperationException('No hay una caja abierta en este celular.');
    final when = (at ?? DateTime.now()).toUtc();
    final expected = await expectedCash(cash, until: when);
    await db.writeWithOp(
      opType: 'cash.close',
      entityType: 'cash_session',
      entityId: cash.id,
      occurredAt: when,
      payload: {'id': cash.id, 'counted_cash': formatMoney(counted)},
      write: () => (db.update(db.localCashSessions)..where((c) => c.id.equals(cash.id))).write(
        LocalCashSessionsCompanion(
          status: const Value('closed'),
          closedAt: Value(when.millisecondsSinceEpoch),
          expectedCash: Value(formatMoney(expected)),
          countedCash: Value(formatMoney(counted)),
        ),
      ),
    );
    return (expected: expected, difference: counted - expected);
  }

  Future<void> applyServerCash(Map<String, dynamic> data, {required bool fromThisDevice}) {
    int? ms(Object? iso) => iso == null ? null : DateTime.parse(iso as String).toUtc().millisecondsSinceEpoch;
    return db
        .into(db.localCashSessions)
        .insertOnConflictUpdate(
          LocalCashSessionsCompanion.insert(
            id: data['id'] as String,
            status: Value(data['status'] as String),
            openedAt: ms(data['opened_at'])!,
            openingAmount: data['opening_amount'] as String,
            closedAt: Value(ms(data['closed_at'])),
            expectedCash: Value(data['expected_cash'] as String?),
            countedCash: Value(data['counted_cash'] as String?),
            fromThisDevice: Value(fromThisDevice),
          ),
        );
  }

  // ---------------------------------------------------------------------------------- gastos

  /// Gasto del negocio (US-K-03). Si se pagó en efectivo, sale de la caja abierta.
  Future<void> recordExpense({
    required String category,
    required String amount,
    String paymentMethod = 'cash',
    String? description,
    DateTime? at,
  }) async {
    if (!expenseCategories.containsKey(category)) throw OperationException('Elige el tipo de gasto.');
    if (!paymentMethods.contains(paymentMethod)) throw OperationException('Método de pago desconocido.');
    final value = _money(amount);
    final id = newId();
    final when = (at ?? DateTime.now()).toUtc();
    final note = description?.trim() ?? '';
    await db.writeWithOp(
      opType: 'expense.record',
      entityType: 'expense',
      entityId: id,
      occurredAt: when,
      payload: {
        'id': id,
        'category': category,
        'amount': formatMoney(value),
        'payment_method': paymentMethod,
        if (note.isNotEmpty) 'description': note,
      },
      write: () => db
          .into(db.localExpenses)
          .insert(
            LocalExpensesCompanion.insert(
              id: id,
              category: category,
              description: Value(note.isEmpty ? null : note),
              amount: formatMoney(value),
              paymentMethod: paymentMethod,
              occurredAt: when.millisecondsSinceEpoch,
            ),
          ),
    );
  }

  Future<void> voidExpense(String expenseId, {String reason = 'registrado por error'}) async {
    final e = await (db.select(db.localExpenses)..where((x) => x.id.equals(expenseId))).getSingleOrNull();
    if (e == null || e.status != 'recorded') throw OperationException('Ese gasto ya no está vigente.');
    await db.writeWithOp(
      opType: 'expense.void',
      entityType: 'expense',
      entityId: expenseId,
      payload: {'id': expenseId, 'reason': reason},
      write: () => (db.update(
        db.localExpenses,
      )..where((x) => x.id.equals(expenseId))).write(const LocalExpensesCompanion(status: Value('voided'))),
    );
  }

  Future<List<LocalExpense>> todayExpenses({DateTime? now}) {
    final today = now ?? DateTime.now();
    final start = DateTime(today.year, today.month, today.day).toUtc().millisecondsSinceEpoch;
    return (db.select(db.localExpenses)
          ..where((e) => e.occurredAt.isBiggerOrEqualValue(start))
          ..orderBy([(e) => OrderingTerm.desc(e.occurredAt)]))
        .get();
  }

  Future<void> applyServerExpense(Map<String, dynamic> data) => db
      .into(db.localExpenses)
      .insertOnConflictUpdate(
        LocalExpensesCompanion.insert(
          id: data['id'] as String,
          category: data['category'] as String,
          description: Value(data['description'] as String?),
          amount: data['amount'] as String,
          paymentMethod: data['payment_method'] as String,
          occurredAt: DateTime.parse(data['occurred_at'] as String).toUtc().millisecondsSinceEpoch,
          status: Value(data['status'] as String),
        ),
      );
}
