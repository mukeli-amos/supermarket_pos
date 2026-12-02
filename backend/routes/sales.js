
const express = require('express');
const crypto = require('crypto');
const pool = require('../config/database');
const { authenticate, authorizeRoles } = require('../middleware/auth');

const router = express.Router();

router.use(authenticate);
router.use(authorizeRoles(
  'Administrator',
  'Manager',
  'Cashier',
  'Accountant'
));

const positive = value =>
  Number.isFinite(Number(value)) && Number(value) > 0;

const nonNegative = value =>
  Number.isFinite(Number(value)) && Number(value) >= 0;

function getSaleId(value) {
  const cleaned = String(value).trim().replace(/^SALE-/i, '');
  const id = Number(cleaned);

  return Number.isSafeInteger(id) && id > 0 ? id : null;
}

// ======================================================
// GET /api/sales
// Retrieve sales history with search, filters and paging.
// ======================================================

router.get('/', async (req, res) => {
  try {
    const {
      search = '',
      payment_method,
      sale_status,
      from,
      to,
    } = req.query;

    const page = Math.max(1, parseInt(req.query.page, 10) || 1);
    const limit = Math.min(
      100,
      Math.max(1, parseInt(req.query.limit, 10) || 20)
    );
    const offset = (page - 1) * limit;

    const conditions = [];
    const params = [];

    if (search.trim()) {
      params.push(`%${search.trim()}%`);
      const position = params.length;

      conditions.push(`(
        s.id::text ILIKE $${position}
        OR s.client_sale_id::text ILIKE $${position}
        OR ('SALE-' || LPAD(s.id::text, 6, '0')) ILIKE $${position}
      )`);
    }

    if (payment_method) {
      if (!['cash', 'mpesa', 'bank_card'].includes(payment_method)) {
        return res.status(400).json({
          success: false,
          message: 'Invalid payment method.',
        });
      }

      params.push(payment_method);
      conditions.push(
        `EXISTS (
          SELECT 1 FROM payments px
          WHERE px.sale_id = s.id
          AND px.payment_method = $${params.length}
        )`
      );
    }

    if (sale_status) {
      if (!['completed', 'voided', 'refunded'].includes(sale_status)) {
        return res.status(400).json({
          success: false,
          message: 'Invalid sale status.',
        });
      }

      params.push(sale_status);
      conditions.push(`s.sale_status = $${params.length}`);
    }

    if (from) {
      if (!/^\d{4}-\d{2}-\d{2}$/.test(from)) {
        return res.status(400).json({
          success: false,
          message: 'Invalid start date. Use YYYY-MM-DD.',
        });
      }

      params.push(from);
      conditions.push(`s.created_at::date >= $${params.length}::date`);
    }

    if (to) {
      if (!/^\d{4}-\d{2}-\d{2}$/.test(to)) {
        return res.status(400).json({
          success: false,
          message: 'Invalid end date. Use YYYY-MM-DD.',
        });
      }

      params.push(to);
      conditions.push(`s.created_at::date <= $${params.length}::date`);
    }

    const whereClause = conditions.length
      ? `WHERE ${conditions.join(' AND ')}`
      : '';

    const countResult = await pool.query(
      `SELECT COUNT(*) AS total
       FROM sales s
       ${whereClause}`,
      params
    );

    const totalRecords = Number(countResult.rows[0].total);

    const salesResult = await pool.query(
      `SELECT
         s.id,
         s.client_sale_id,
         ('SALE-' || LPAD(s.id::text, 6, '0')) AS receipt_number,
         s.user_id AS cashier_id,
         s.customer_id,
         s.subtotal,
         s.discount,
         s.tax_amount,
         s.total_amount,
         s.sale_status,
         s.created_at AS sale_date,
         p.payment_method,
         p.payment_status,
         p.reference_number
       FROM sales s
       LEFT JOIN LATERAL (
         SELECT payment_method, payment_status, reference_number
         FROM payments
         WHERE sale_id = s.id
         ORDER BY id DESC
         LIMIT 1
       ) p ON true
       ${whereClause}
       ORDER BY s.created_at DESC, s.id DESC
       LIMIT $${params.length + 1}
       OFFSET $${params.length + 2}`,
      [...params, limit, offset]
    );

    return res.json({
      success: true,
      sales: salesResult.rows,
      pagination: {
        page,
        limit,
        total_records: totalRecords,
        total_pages: Math.ceil(totalRecords / limit),
      },
    });

  } catch (error) {
    console.error('Get sales history error:', error);

    return res.status(500).json({
      success: false,
      message: 'Failed to retrieve sales.',
    });
  }
});

// ======================================================
// GET /api/sales/transactions
// Retrieve all payment transactions.
// ======================================================

router.get('/transactions', async (req, res) => {
  try {
    const {
      search = '',
      payment_method,
      payment_status,
      from,
      to,
    } = req.query;

    const page = Math.max(1, parseInt(req.query.page, 10) || 1);
    const limit = Math.min(
      100,
      Math.max(1, parseInt(req.query.limit, 10) || 20)
    );
    const offset = (page - 1) * limit;

    const conditions = [];
    const params = [];

    if (search.trim()) {
      params.push(`%${search.trim()}%`);
      const position = params.length;

      conditions.push(`(
        s.id::text ILIKE $${position}
        OR ('SALE-' || LPAD(s.id::text, 6, '0')) ILIKE $${position}
        OR COALESCE(p.reference_number, '') ILIKE $${position}
        OR p.id::text ILIKE $${position}
      )`);
    }

    if (payment_method) {
      if (!['cash', 'mpesa', 'bank_card'].includes(payment_method)) {
        return res.status(400).json({
          success: false,
          message: 'Invalid payment method.',
        });
      }

      params.push(payment_method);
      conditions.push(`p.payment_method = $${params.length}`);
    }

    if (payment_status) {
      if (!['pending', 'successful', 'failed'].includes(payment_status)) {
        return res.status(400).json({
          success: false,
          message: 'Invalid payment status.',
        });
      }

      params.push(payment_status);
      conditions.push(`p.payment_status = $${params.length}`);
    }

    if (from) {
      if (!/^\d{4}-\d{2}-\d{2}$/.test(from)) {
        return res.status(400).json({
          success: false,
          message: 'Invalid start date. Use YYYY-MM-DD.',
        });
      }

      params.push(from);
      conditions.push(`p.created_at::date >= $${params.length}::date`);
    }

    if (to) {
      if (!/^\d{4}-\d{2}-\d{2}$/.test(to)) {
        return res.status(400).json({
          success: false,
          message: 'Invalid end date. Use YYYY-MM-DD.',
        });
      }

      params.push(to);
      conditions.push(`p.created_at::date <= $${params.length}::date`);
    }

    const whereClause = conditions.length
      ? `WHERE ${conditions.join(' AND ')}`
      : '';

    const countResult = await pool.query(
      `SELECT COUNT(*) AS total
       FROM payments p
       JOIN sales s ON s.id = p.sale_id
       ${whereClause}`,
      params
    );

    const totalRecords = Number(countResult.rows[0].total);

    const result = await pool.query(
      `SELECT
         p.id AS transaction_id,
         p.sale_id,
         ('SALE-' || LPAD(s.id::text, 6, '0')) AS receipt_number,
         p.payment_method,
         p.amount,
         p.reference_number,
         p.payment_status,
         p.created_at AS transaction_date,
         s.sale_status,
         s.total_amount
       FROM payments p
       JOIN sales s ON s.id = p.sale_id
       ${whereClause}
       ORDER BY p.created_at DESC, p.id DESC
       LIMIT $${params.length + 1}
       OFFSET $${params.length + 2}`,
      [...params, limit, offset]
    );

    return res.json({
      success: true,
      transactions: result.rows,
      pagination: {
        page,
        limit,
        total_records: totalRecords,
        total_pages: Math.ceil(totalRecords / limit),
      },
      total_records: totalRecords,
      total_pages: Math.ceil(totalRecords / limit),
    });

  } catch (error) {
    console.error('Get payment transactions error:', error);

    return res.status(500).json({
      success: false,
      message: 'Failed to retrieve payment transactions.',
    });
  }
});


// ======================================================
// GET /api/sales/:id
// Retrieve one sale and its complete receipt details.
// Accepts either 1 or SALE-000001.
// ======================================================

router.get('/:id', async (req, res) => {
  try {
    const saleId = getSaleId(req.params.id);

    if (!saleId) {
      return res.status(400).json({
        success: false,
        message: 'Invalid receipt number or sale ID.',
      });
    }

    const saleResult = await pool.query(
      `SELECT
         s.*,
         ('SALE-' || LPAD(s.id::text, 6, '0')) AS receipt_number
       FROM sales s
       WHERE s.id = $1`,
      [saleId]
    );

    if (!saleResult.rows.length) {
      return res.status(404).json({
        success: false,
        message: 'Sale not found.',
      });
    }

    const sale = saleResult.rows[0];

    const itemsResult = await pool.query(
      `SELECT
         si.id,
         si.product_id,
         p.product_name,
         si.unit_id,
         u.unit_name,
         si.quantity,
         si.conversion_factor,
         si.base_quantity,
         si.unit_price,
         si.cost_price,
         si.discount,
         si.line_total
       FROM sale_items si
       LEFT JOIN products p ON p.id = si.product_id
       LEFT JOIN units u ON u.id = si.unit_id
       WHERE si.sale_id = $1
       ORDER BY si.id`,
      [saleId]
    );

    const paymentsResult = await pool.query(
      `SELECT
         id,
         payment_method,
         amount,
         reference_number,
         payment_status,
         created_at
       FROM payments
       WHERE sale_id = $1
       ORDER BY id`,
      [saleId]
    );

    const receipt = {
      receipt_number: sale.receipt_number,
      sale_id: sale.id,
      sale_date: sale.created_at,
      cashier_id: sale.user_id,
      customer_id: sale.customer_id,
      items: itemsResult.rows,
      subtotal: sale.subtotal,
      discount: sale.discount,
      tax_amount: sale.tax_amount,
      total_amount: sale.total_amount,
      sale_status: sale.sale_status,
      payments: paymentsResult.rows,
    };

    return res.json({
      success: true,
      sale,
      receipt,
      items: itemsResult.rows,
      payments: paymentsResult.rows,
    });

  } catch (error) {
    console.error('Get sale details error:', error);

    return res.status(500).json({
      success: false,
      message: 'Failed to retrieve sale details.',
    });
  }
});

// ======================================================
// POST /api/sales
// Create a sale and generate its receipt.
// ======================================================

router.post('/', async (req, res) => {
  const {
    items,
    payment_method,
    reference_number,
    customer_id = null,
    discount = 0,
    tax_amount = 0,
    client_sale_id,
  } = req.body;

  if (!Array.isArray(items) || !items.length) {
    return res.status(400).json({
      success: false,
      message: 'Add at least one product to the sale.',
    });
  }

  if (!['cash', 'mpesa', 'bank_card'].includes(payment_method)) {
    return res.status(400).json({
      success: false,
      message: 'Select a valid payment method.',
    });
  }

  if (!nonNegative(discount) || !nonNegative(tax_amount)) {
    return res.status(400).json({
      success: false,
      message: 'Discount and tax must be zero or greater.',
    });
  }

  if (!req.user?.userId) {
    return res.status(401).json({
      success: false,
      message: 'Please log in again.',
    });
  }

  const normalizedItems = [];

  for (const item of items) {
    const productId = Number(item.product_id);
    const unitId = Number(item.unit_id);
    const quantity = Number(item.quantity);
    const itemDiscount = Number(item.discount ?? 0);

    if (
      !Number.isSafeInteger(productId) || productId <= 0 ||
      !Number.isSafeInteger(unitId) || unitId <= 0 ||
      !positive(quantity) ||
      !nonNegative(itemDiscount)
    ) {
      return res.status(400).json({
        success: false,
        message: 'Invalid product, unit, quantity or discount.',
      });
    }

    normalizedItems.push({
      product_id: productId,
      unit_id: unitId,
      quantity,
      discount: itemDiscount,
    });
  }

  let client;

  try {
    client = await pool.connect();
    await client.query('BEGIN');

    const productIds = [
      ...new Set(normalizedItems.map(item => item.product_id)),
    ].sort((a, b) => a - b);

    const productsResult = await client.query(
      `SELECT id, product_name, cost_price, stock_on_hand, is_active
       FROM products
       WHERE id = ANY($1::bigint[])
       ORDER BY id
       FOR UPDATE`,
      [productIds]
    );

    const products = new Map(
      productsResult.rows.map(product => [Number(product.id), product])
    );

    const preparedItems = [];
    const requiredStock = new Map();

    let subtotal = 0;
    let itemDiscountTotal = 0;

    for (const item of normalizedItems) {
      const product = products.get(item.product_id);

      if (!product || !product.is_active) {
        throw new Error(`Product ${item.product_id} is unavailable.`);
      }

      const unitResult = await client.query(
        `SELECT pu.unit_id, pu.conversion_factor,
                pu.selling_price, u.unit_name
         FROM product_units pu
         JOIN units u ON u.id = pu.unit_id
         WHERE pu.product_id = $1 AND pu.unit_id = $2`,
        [item.product_id, item.unit_id]
      );

      if (!unitResult.rows.length) {
        throw new Error(
          `${product.product_name} does not support this selling unit.`
        );
      }

      const unit = unitResult.rows[0];
      const factor = Number(unit.conversion_factor);
      const price = Number(unit.selling_price);
      const cost = Number(product.cost_price);

      if (!positive(factor) || !nonNegative(price)) {
        throw new Error(`Invalid price or unit for ${product.product_name}.`);
      }

      const baseQuantity = Number((item.quantity * factor).toFixed(4));
      const gross = Number((item.quantity * price).toFixed(2));

      if (item.discount > gross) {
        throw new Error(`Discount exceeds ${product.product_name}'s value.`);
      }

      const lineTotal = Number((gross - item.discount).toFixed(2));

      subtotal += gross;
      itemDiscountTotal += item.discount;

      requiredStock.set(
        item.product_id,
        Number((
          (requiredStock.get(item.product_id) || 0) + baseQuantity
        ).toFixed(4))
      );

      preparedItems.push({
        product_id: item.product_id,
        product_name: product.product_name,
        unit_id: item.unit_id,
        unit_name: unit.unit_name,
        quantity: item.quantity,
        conversion_factor: factor,
        base_quantity: baseQuantity,
        unit_price: price,
        cost_price: cost,
        discount: item.discount,
        line_total: lineTotal,
      });
    }

    subtotal = Number(subtotal.toFixed(2));
    itemDiscountTotal = Number(itemDiscountTotal.toFixed(2));

    const totalDiscount = Number(
      (Number(discount) + itemDiscountTotal).toFixed(2)
    );

    if (totalDiscount > subtotal) {
      throw new Error('Discount cannot exceed the sale subtotal.');
    }

    const tax = Number(tax_amount);

    const totalAmount = Number(
      (subtotal - totalDiscount + tax).toFixed(2)
    );

    if (totalAmount <= 0) {
      throw new Error('Sale total must be greater than zero.');
    }

    for (const [productId, required] of requiredStock) {
      const product = products.get(productId);

      if (Number(product.stock_on_hand) < required) {
        throw new Error(`Insufficient stock for ${product.product_name}.`);
      }
    }

    const saleId = client_sale_id || crypto.randomUUID();

    const paymentStatus =
      payment_method === 'mpesa' ? 'pending' : 'successful';

    const saleResult = await client.query(
      `INSERT INTO sales (
         client_sale_id, user_id, customer_id,
         subtotal, discount, tax_amount, total_amount, sale_status
       )
       VALUES ($1, $2, $3, $4, $5, $6, $7, 'completed')
       RETURNING *`,
      [
        saleId,
        req.user.userId,
        customer_id || null,
        subtotal,
        totalDiscount,
        tax,
        totalAmount,
      ]
    );

    const sale = saleResult.rows[0];

    for (const item of preparedItems) {
      await client.query(
        `INSERT INTO sale_items (
           sale_id, product_id, unit_id, quantity,
           conversion_factor, base_quantity, unit_price,
           cost_price, discount, line_total
         )
         VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10)`,
        [
          sale.id,
          item.product_id,
          item.unit_id,
          item.quantity,
          item.conversion_factor,
          item.base_quantity,
          item.unit_price,
          item.cost_price,
          item.discount,
          item.line_total,
        ]
      );
    }

    for (const [productId, required] of requiredStock) {
      const result = await client.query(
        `UPDATE products
         SET stock_on_hand = stock_on_hand - $1
         WHERE id = $2 AND stock_on_hand >= $1
         RETURNING id`,
        [required, productId]
      );

      if (!result.rows.length) {
        throw new Error('Stock changed during checkout. Try again.');
      }
    }

    const paymentResult = await client.query(
      `INSERT INTO payments (
         sale_id, payment_method, amount,
         reference_number, payment_status
       )
       VALUES ($1,$2,$3,$4,$5)
       RETURNING *`,
      [
        sale.id,
        payment_method,
        totalAmount,
        reference_number?.trim() || null,
        paymentStatus,
      ]
    );

    const payment = paymentResult.rows[0];

    await client.query('COMMIT');

    return res.status(201).json({
      success: true,
      message: paymentStatus === 'pending'
        ? 'Sale saved. M-Pesa payment is awaiting confirmation.'
        : 'Sale completed successfully.',
      receipt: {
        receipt_number: `SALE-${String(sale.id).padStart(6, '0')}`,
        sale_id: sale.id,
        sale_date: sale.created_at,
        cashier_id: req.user.userId,
        items: preparedItems,
        subtotal,
        discount: totalDiscount,
        tax_amount: tax,
        total_amount: totalAmount,
        payment_method,
        payment_status: paymentStatus,
        reference_number: payment.reference_number,
      },
      sale,
      items: preparedItems,
      payment,
    });

  } catch (error) {
    if (client) {
      try {
        await client.query('ROLLBACK');
      } catch (rollbackError) {
        console.error('Rollback error:', rollbackError.message);
      }
    }

    console.error('Create sale error:', error);

    if (error.code === '23505') {
      return res.status(409).json({
        success: false,
        message: 'This sale has already been submitted.',
      });
    }

    return res.status(400).json({
      success: false,
      message: error.message || 'Failed to complete sale.',
    });

  } finally {
    if (client) client.release();
  }
});

module.exports = router;
