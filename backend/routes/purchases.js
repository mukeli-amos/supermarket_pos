
const express = require('express');
const pool = require('../config/database');
const { authenticate, authorizeRoles } = require('../middleware/auth');

const router = express.Router();

router.use(authenticate);
router.use(authorizeRoles('Administrator', 'Manager'));

// GET /api/purchases
// Retrieve purchases with supplier details and item counts.
router.get('/', async (req, res) => {
  try {
    const { search, status } = req.query;

    let query = `
      SELECT
        p.id,
        p.supplier_id,
        s.supplier_name,
        p.user_id,
        p.invoice_number,
        p.purchase_date,
        p.subtotal,
        p.discount,
        p.total_amount,
        p.purchase_status,
        COUNT(DISTINCT pi.id)::int AS item_count
      FROM purchases p
      JOIN suppliers s ON s.id = p.supplier_id
      LEFT JOIN purchase_items pi ON pi.purchase_id = p.id
      WHERE 1 = 1
    `;

    const values = [];

    if (search && search.trim()) {
      values.push(`%${search.trim()}%`);
      query += `
        AND (
          COALESCE(p.invoice_number, '') ILIKE $${values.length}
          OR s.supplier_name ILIKE $${values.length}
        )
      `;
    }

    if (status && status.trim()) {
      values.push(status.trim());
      query += ` AND p.purchase_status = $${values.length}`;
    }

    query += `
      GROUP BY p.id, s.supplier_name
      ORDER BY p.purchase_date DESC, p.id DESC
    `;

    const result = await pool.query(query, values);

    res.json({
      success: true,
      purchases: result.rows,
    });
  } catch (error) {
    console.error('Get purchases error:', error.message);

    res.status(500).json({
      success: false,
      message: 'Failed to retrieve purchases.',
    });
  }
});

// GET /api/purchases/:id
// Retrieve one purchase and its items.
router.get('/:id', async (req, res) => {
  try {
    const purchaseId = Number(req.params.id);

    if (!Number.isSafeInteger(purchaseId) || purchaseId <= 0) {
      return res.status(400).json({
        success: false,
        message: 'Invalid purchase ID.',
      });
    }

    const purchaseResult = await pool.query(
      `
      SELECT
        p.*,
        s.supplier_name,
        s.phone AS supplier_phone,
        s.email AS supplier_email
      FROM purchases p
      JOIN suppliers s ON s.id = p.supplier_id
      WHERE p.id = $1
      `,
      [purchaseId]
    );

    if (purchaseResult.rows.length === 0) {
      return res.status(404).json({
        success: false,
        message: 'Purchase not found.',
      });
    }

    const itemsResult = await pool.query(
      `
      SELECT
        pi.id,
        pi.product_id,
        pr.product_name,
        pr.sku,
        pi.unit_id,
        u.unit_name,
        u.abbreviation,
        pi.quantity,
        pi.conversion_factor,
        pi.base_quantity,
        pi.unit_cost,
        pi.line_total AS item_total
      FROM purchase_items pi
      JOIN products pr ON pr.id = pi.product_id
      JOIN units u ON u.id = pi.unit_id
      WHERE pi.purchase_id = $1
      ORDER BY pi.id
      `,
      [purchaseId]
    );

    res.json({
      success: true,
      purchase: purchaseResult.rows[0],
      items: itemsResult.rows,
    });
  } catch (error) {
    console.error('Get purchase details error:', error.message);

    res.status(500).json({
      success: false,
      message: 'Failed to retrieve purchase details.',
    });
  }
});

// POST /api/purchases
// Create a received purchase, update stock and record stock movements.
router.post('/', async (req, res) => {
  const {
    supplier_id,
    invoice_number,
    purchase_date,
    discount = 0,
    items,
  } = req.body;

  const supplierId = Number(supplier_id);
  const discountAmount = Number(discount);

  if (
    !Number.isSafeInteger(supplierId) ||
    supplierId <= 0 ||
    !Array.isArray(items) ||
    items.length === 0
  ) {
    return res.status(400).json({
      success: false,
      message: 'Select a supplier and provide at least one purchase item.',
    });
  }

  if (!Number.isFinite(discountAmount) || discountAmount < 0) {
    return res.status(400).json({
      success: false,
      message: 'Enter a valid discount amount.',
    });
  }

  if (!req.user || !req.user.userId) {
    return res.status(401).json({
      success: false,
      message: 'Your login session is invalid. Please log in again.',
    });
  }

  let client;

  try {
    client = await pool.connect();

    await client.query('BEGIN');

    // Confirm that the supplier exists.
    // The suppliers table does not have an is_active column.
    const supplierResult = await client.query(
      `
      SELECT id
      FROM suppliers
      WHERE id = $1
      `,
      [supplierId]
    );

    if (supplierResult.rows.length === 0) {
      throw new Error('Selected supplier does not exist.');
    }

    const purchaseItems = [];
    let subtotal = 0;

    for (const item of items) {
      const productId = Number(item.product_id);
      const unitId = Number(item.unit_id);
      const quantity = Number(item.quantity);
      const unitCost = Number(item.unit_cost);

      if (
        !Number.isSafeInteger(productId) ||
        productId <= 0 ||
        !Number.isSafeInteger(unitId) ||
        unitId <= 0 ||
        !Number.isFinite(quantity) ||
        quantity <= 0 ||
        !Number.isFinite(unitCost) ||
        unitCost < 0
      ) {
        throw new Error(
          'Each purchase item must have a valid product, unit, quantity and unit cost.'
        );
      }

      // Confirm product and selected unit.
      // Lock the product row while processing the purchase.
      const productResult = await client.query(
        `
        SELECT
          p.id,
          p.product_name,
          pu.unit_id,
          pu.conversion_factor
        FROM products p
        JOIN product_units pu ON pu.product_id = p.id
        WHERE p.id = $1
          AND pu.unit_id = $2
          AND p.is_active = TRUE
        FOR UPDATE OF p
        `,
        [productId, unitId]
      );

      if (productResult.rows.length === 0) {
        throw new Error(
          `Product ID ${productId} is inactive or does not support the selected unit.`
        );
      }

      const conversionFactor = Number(
        productResult.rows[0].conversion_factor
      );

      if (!Number.isFinite(conversionFactor) || conversionFactor <= 0) {
        throw new Error(
          `Invalid unit conversion for ${productResult.rows[0].product_name}.`
        );
      }

      const baseQuantity = Number(
        (quantity * conversionFactor).toFixed(4)
      );

      const lineTotal = Number(
        (quantity * unitCost).toFixed(2)
      );

      if (
        !Number.isFinite(baseQuantity) ||
        baseQuantity <= 0 ||
        !Number.isFinite(lineTotal)
      ) {
        throw new Error(
          `Invalid quantity or total for ${productResult.rows[0].product_name}.`
        );
      }

      subtotal += lineTotal;

      purchaseItems.push({
        product_id: productId,
        product_name: productResult.rows[0].product_name,
        unit_id: unitId,
        quantity,
        conversion_factor: conversionFactor,
        base_quantity: baseQuantity,
        unit_cost: unitCost,
        line_total: lineTotal,
      });
    }

    subtotal = Number(subtotal.toFixed(2));

    if (discountAmount > subtotal) {
      throw new Error(
        'Discount cannot be greater than the purchase subtotal.'
      );
    }

    const totalAmount = Number(
      (subtotal - discountAmount).toFixed(2)
    );

    const cleanInvoiceNumber =
      typeof invoice_number === 'string' && invoice_number.trim()
        ? invoice_number.trim()
        : null;

    // Save purchase as received because stock is updated immediately.
    const purchaseResult = await client.query(
      `
      INSERT INTO purchases (
        supplier_id,
        user_id,
        invoice_number,
        purchase_date,
        subtotal,
        discount,
        total_amount,
        purchase_status
      )
      VALUES (
        $1,
        $2,
        $3,
        COALESCE($4::timestamptz, NOW()),
        $5,
        $6,
        $7,
        'received'
      )
      RETURNING *
      `,
      [
        supplierId,
        req.user.userId,
        cleanInvoiceNumber,
        purchase_date || null,
        subtotal,
        discountAmount,
        totalAmount,
      ]
    );

    const purchase = purchaseResult.rows[0];

    // Save purchase items, update stock and record movements.
    for (const item of purchaseItems) {
      // Insert purchase item, including required line_total.
      await client.query(
        `
        INSERT INTO purchase_items (
          purchase_id,
          product_id,
          unit_id,
          quantity,
          conversion_factor,
          base_quantity,
          unit_cost,
          line_total
        )
        VALUES ($1, $2, $3, $4, $5, $6, $7, $8)
        `,
        [
          purchase.id,
          item.product_id,
          item.unit_id,
          item.quantity,
          item.conversion_factor,
          item.base_quantity,
          item.unit_cost,
          item.line_total,
        ]
      );

      // Increase product stock exactly once.
      await client.query(
        `
        UPDATE products
        SET stock_on_hand = stock_on_hand + $1
        WHERE id = $2
        `,
        [item.base_quantity, item.product_id]
      );

      // Record the purchase in stock movement history.
      // This records the movement only; it does not update stock again.
      await client.query(
        `
        INSERT INTO stock_movements (
          product_id,
          movement_type,
          quantity_change,
          reference_type,
          reference_id,
          user_id,
          notes
        )
        VALUES ($1, 'purchase', $2, 'purchase', $3, $4, $5)
        `,
        [
          item.product_id,
          item.base_quantity,
          purchase.id,
          req.user.userId,
          cleanInvoiceNumber
            ? `Purchase invoice ${cleanInvoiceNumber}`
            : `Purchase #${purchase.id}`,
        ]
      );
    }

    await client.query('COMMIT');

    res.status(201).json({
      success: true,
      message: 'Purchase saved successfully. Inventory stock has been updated.',
      purchase,
    });
  } catch (error) {
    if (client) {
      await client.query('ROLLBACK').catch(() => {});
    }

    console.error('Create purchase error:', error.message);

    if (error.code === '23505') {
      return res.status(409).json({
        success: false,
        message: 'This invoice number already exists.',
      });
    }

    res.status(400).json({
      success: false,
      message: error.message || 'Failed to create purchase.',
    });
  } finally {
    if (client) {
      client.release();
    }
  }
});

module.exports = router;
