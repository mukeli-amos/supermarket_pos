
const express = require('express');
const pool = require('../config/database');
const {
  authenticate,
  authorizeRoles,
} = require('../middleware/auth');

const router = express.Router();

router.use(authenticate);

const managersOnly = authorizeRoles('Administrator', 'Manager');
const LOW_STOCK_THRESHOLD = 100;

function validPositiveNumber(value) {
  return (
    value !== undefined &&
    value !== null &&
    value !== '' &&
    Number.isFinite(Number(value)) &&
    Number(value) > 0
  );
}

// GET /api/inventory
router.get('/', async (req, res) => {
  try {
    const { search, stock_status } = req.query;

    const result = await pool.query(
      `
      SELECT
        p.id,
        p.product_name,
        p.sku,
        p.barcode,
        p.category_id,
        COALESCE(c.category_name, 'Uncategorised') AS category_name,
        p.base_unit_id,
        COALESCE(u.unit_name, 'Unit') AS unit_name,
        COALESCE(u.abbreviation, '') AS unit_abbreviation,
        p.cost_price,
        p.stock_on_hand,
        p.reorder_level,
        p.is_active,
        CASE
          WHEN p.stock_on_hand <= 0 THEN 'out_of_stock'
          WHEN p.stock_on_hand < $3 THEN 'low_stock'
          ELSE 'in_stock'
        END AS stock_status
      FROM products p
      LEFT JOIN categories c ON c.id = p.category_id
      LEFT JOIN units u ON u.id = p.base_unit_id
      WHERE
        (
          $1::text IS NULL
          OR p.product_name ILIKE '%' || $1 || '%'
          OR p.sku ILIKE '%' || $1 || '%'
          OR p.barcode ILIKE '%' || $1 || '%'
          OR c.category_name ILIKE '%' || $1 || '%'
        )
        AND (
          $2::text IS NULL
          OR CASE
            WHEN p.stock_on_hand <= 0 THEN 'out_of_stock'
            WHEN p.stock_on_hand < $3 THEN 'low_stock'
            ELSE 'in_stock'
          END = $2
        )
      ORDER BY p.product_name ASC
      `,
      [
        search && search.trim() ? search.trim() : null,
        stock_status && stock_status !== 'All'
          ? stock_status
          : null,
        LOW_STOCK_THRESHOLD,
      ]
    );

    const summary = await pool.query(
      `
      SELECT
        COUNT(*)::int AS total_products,
        COALESCE(SUM(stock_on_hand), 0) AS total_stock_units,
        COUNT(*) FILTER (
          WHERE stock_on_hand > 0
            AND stock_on_hand < $1
        )::int AS low_stock_products,
        COUNT(*) FILTER (
          WHERE stock_on_hand <= 0
        )::int AS out_of_stock_products
      FROM products
      WHERE is_active = TRUE
      `,
      [LOW_STOCK_THRESHOLD]
    );

    res.json({
      success: true,
      inventory: result.rows,
      summary: summary.rows[0],
      total: result.rows.length,
    });
  } catch (error) {
    console.error('Get inventory error:', error);

    res.status(500).json({
      success: false,
      message: 'Failed to retrieve inventory.',
    });
  }
});

// GET /api/inventory/movements
router.get('/movements', async (req, res) => {
  try {
    const { search, movement_type } = req.query;

    const result = await pool.query(
      `
      SELECT
        sm.id,
        sm.product_id,
        p.product_name,
        p.sku,
        sm.user_id,
        u.fullname AS staff_name,
        u.fullname AS performed_by,
        sm.movement_type AS source_movement_type,
        CASE
          WHEN sm.movement_type = 'adjustment'
               AND sm.quantity_change > 0 THEN 'increase'
          WHEN sm.movement_type = 'adjustment'
               AND sm.quantity_change < 0 THEN 'decrease'
          ELSE sm.movement_type
        END AS movement_type,
        ABS(sm.quantity_change) AS quantity,
        sm.quantity_change,
        sm.notes AS reason,
        sm.created_at
      FROM stock_movements sm
      JOIN products p ON p.id = sm.product_id
      LEFT JOIN users u ON u.id = sm.user_id
      WHERE
        (
          $1::text IS NULL
          OR p.product_name ILIKE '%' || $1 || '%'
          OR p.sku ILIKE '%' || $1 || '%'
          OR sm.notes ILIKE '%' || $1 || '%'
        )
        AND (
          $2::text IS NULL
          OR (
            $2 IN ('increase', 'decrease')
            AND sm.movement_type = 'adjustment'
            AND (
              ($2 = 'increase' AND sm.quantity_change > 0)
              OR
              ($2 = 'decrease' AND sm.quantity_change < 0)
            )
          )
          OR (
            $2 NOT IN ('increase', 'decrease')
            AND sm.movement_type = $2
          )
        )
      ORDER BY sm.created_at DESC, sm.id DESC
      LIMIT 200
      `,
      [
        search && search.trim() ? search.trim() : null,
        movement_type && movement_type !== 'All'
          ? movement_type
          : null,
      ]
    );

    res.json({
      success: true,
      movements: result.rows,
      total: result.rows.length,
    });
  } catch (error) {
    console.error('Get stock movements error:', error);

    res.status(500).json({
      success: false,
      message: 'Failed to retrieve stock movement history.',
    });
  }
});

// POST /api/inventory/adjustments
router.post('/adjustments', managersOnly, async (req, res) => {
  let client;
  let transactionStarted = false;

  try {
    const {
      product_id,
      movement_type,
      quantity,
      reason,
    } = req.body;

    if (!product_id || !Number.isInteger(Number(product_id))) {
      return res.status(400).json({
        success: false,
        message: 'A valid product is required.',
      });
    }

    if (!['increase', 'decrease'].includes(movement_type)) {
      return res.status(400).json({
        success: false,
        message: 'Movement type must be increase or decrease.',
      });
    }

    if (!validPositiveNumber(quantity)) {
      return res.status(400).json({
        success: false,
        message: 'Enter a valid quantity greater than zero.',
      });
    }

    if (typeof reason !== 'string' || !reason.trim()) {
      return res.status(400).json({
        success: false,
        message: 'Please provide a reason for the adjustment.',
      });
    }

    client = await pool.connect();

    await client.query('BEGIN');
    transactionStarted = true;

    const productResult = await client.query(
      `
      SELECT id, product_name, stock_on_hand
      FROM products
      WHERE id = $1
      FOR UPDATE
      `,
      [Number(product_id)]
    );

    if (productResult.rows.length === 0) {
      await client.query('ROLLBACK');
      transactionStarted = false;

      return res.status(404).json({
        success: false,
        message: 'Product not found.',
      });
    }

    const product = productResult.rows[0];
    const previousStock = Number(product.stock_on_hand);
    const adjustmentQuantity = Number(quantity);

    const signedQuantity =
      movement_type === 'increase'
        ? adjustmentQuantity
        : -adjustmentQuantity;

    const newStock = previousStock + signedQuantity;

    if (newStock < 0) {
      await client.query('ROLLBACK');
      transactionStarted = false;

      return res.status(400).json({
        success: false,
        message: 'Insufficient stock. Stock cannot become negative.',
      });
    }

    await client.query(
      `
      UPDATE products
      SET stock_on_hand = $1
      WHERE id = $2
      `,
      [newStock, product.id]
    );

    const movementResult = await client.query(
      `
      INSERT INTO stock_movements (
        product_id,
        user_id,
        movement_type,
        quantity_change,
        notes
      )
      VALUES ($1, $2, 'adjustment', $3, $4)
      RETURNING *
      `,
      [
        product.id,
        req.user.userId,
        signedQuantity,
        reason.trim(),
      ]
    );

    await client.query('COMMIT');
    transactionStarted = false;

    res.status(201).json({
      success: true,
      message: 'Stock adjusted successfully.',
      product: {
        id: product.id,
        product_name: product.product_name,
        previous_stock: previousStock,
        new_stock: newStock,
      },
      movement: movementResult.rows[0],
    });
  } catch (error) {
    if (client && transactionStarted) {
      await client.query('ROLLBACK');
    }

    console.error('Stock adjustment error:', error);

    res.status(500).json({
      success: false,
      message: 'Failed to adjust stock.',
    });
  } finally {
    if (client) {
      client.release();
    }
  }
});

module.exports = router;

