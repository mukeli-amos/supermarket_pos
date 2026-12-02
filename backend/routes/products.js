const express = require('express');
const pool = require('../config/database');
const {
  authenticate,
  authorizeRoles,
} = require('../middleware/auth');

const router = express.Router();

router.use(authenticate);

const managersOnly = authorizeRoles('Administrator', 'Manager');

function isPositiveNumber(value) {
  return Number.isFinite(Number(value)) && Number(value) > 0;
}

function isNonNegativeNumber(value) {
  return Number.isFinite(Number(value)) && Number(value) >= 0;
}

// GET /api/products/categories
// Retrieve product categories.
router.get('/categories', async (req, res) => {
  try {
    const result = await pool.query(`
      SELECT id, category_name, description
      FROM categories
      ORDER BY category_name ASC
    `);

    res.json({
      success: true,
      categories: result.rows,
    });
  } catch (error) {
    console.error('Get categories error:', error.message);
    res.status(500).json({
      success: false,
      message: 'Failed to retrieve categories.',
    });
  }
});

// POST /api/products/categories
// Add a new category.
router.post('/categories', managersOnly, async (req, res) => {
  try {
    const { category_name, description } = req.body;

    if (!category_name || !category_name.trim()) {
      return res.status(400).json({
        success: false,
        message: 'Category name is required.',
      });
    }

    const result = await pool.query(
      `INSERT INTO categories (category_name, description)
       VALUES ($1, $2)
       RETURNING id, category_name, description`,
      [category_name.trim(), description || null]
    );

    res.status(201).json({
      success: true,
      message: 'Category created successfully.',
      category: result.rows[0],
    });
  } catch (error) {
    console.error('Create category error:', error.message);
    res.status(500).json({
      success: false,
      message: 'Failed to create category.',
    });
  }
});

// GET /api/products/units
// Retrieve available measurement units.
router.get('/units', async (req, res) => {
  try {
    const result = await pool.query(`
      SELECT id, unit_name, abbreviation, unit_type
      FROM units
      ORDER BY unit_name ASC
    `);

    res.json({
      success: true,
      units: result.rows,
    });
  } catch (error) {
    console.error('Get units error:', error.message);
    res.status(500).json({
      success: false,
      message: 'Failed to retrieve units.',
    });
  }
});

// GET /api/products
// Retrieve products, categories, base units and selling units.
router.get('/', async (req, res) => {
  try {
    const { search } = req.query;

    const result = await pool.query(
      `
      SELECT
        p.id,
        p.product_name,
        p.barcode,
        p.sku,
        p.category_id,
        c.category_name,
        p.base_unit_id,
        bu.unit_name AS base_unit_name,
        bu.abbreviation AS base_unit_abbreviation,
        p.cost_price,
        p.stock_on_hand,
        p.reorder_level,
        p.is_active,
        p.created_at,

        COALESCE(
          (
            SELECT json_agg(
              json_build_object(
                'id', pu.id,
                'unit_id', pu.unit_id,
                'unit_name', u.unit_name,
                'abbreviation', u.abbreviation,
                'conversion_factor', pu.conversion_factor,
                'selling_price', pu.selling_price,
                'is_default', pu.is_default
              )
              ORDER BY pu.is_default DESC, u.unit_name ASC
            )
            FROM product_units pu
            JOIN units u ON u.id = pu.unit_id
            WHERE pu.product_id = p.id
          ),
          '[]'::json
        ) AS selling_units

      FROM products p
      LEFT JOIN categories c ON c.id = p.category_id
      LEFT JOIN units bu ON bu.id = p.base_unit_id

      WHERE
        $1::text IS NULL
        OR p.product_name ILIKE '%' || $1 || '%'
        OR p.barcode ILIKE '%' || $1 || '%'
        OR p.sku ILIKE '%' || $1 || '%'

      ORDER BY p.product_name ASC
      `,
      [search && search.trim() ? search.trim() : null]
    );

    res.json({
      success: true,
      products: result.rows,
    });
  } catch (error) {
    console.error('Get products error:', error.message);
    res.status(500).json({
      success: false,
      message: 'Failed to retrieve products.',
    });
  }
});

// GET /api/products/:id
// Retrieve one product.
router.get('/:id', async (req, res) => {
  try {
    const result = await pool.query(
      `
      SELECT
        p.id,
        p.product_name,
        p.barcode,
        p.sku,
        p.category_id,
        c.category_name,
        p.base_unit_id,
        u.unit_name AS base_unit_name,
        p.cost_price,
        p.stock_on_hand,
        p.reorder_level,
        p.is_active
      FROM products p
      LEFT JOIN categories c ON c.id = p.category_id
      LEFT JOIN units u ON u.id = p.base_unit_id
      WHERE p.id = $1
      `,
      [req.params.id]
    );

    if (result.rows.length === 0) {
      return res.status(404).json({
        success: false,
        message: 'Product not found.',
      });
    }

    const units = await pool.query(
      `
      SELECT
        pu.id,
        pu.unit_id,
        u.unit_name,
        u.abbreviation,
        pu.conversion_factor,
        pu.selling_price,
        pu.is_default
      FROM product_units pu
      JOIN units u ON u.id = pu.unit_id
      WHERE pu.product_id = $1
      ORDER BY pu.is_default DESC, u.unit_name ASC
      `,
      [req.params.id]
    );

    res.json({
      success: true,
      product: {
        ...result.rows[0],
        selling_units: units.rows,
      },
    });
  } catch (error) {
    console.error('Get product error:', error.message);
    res.status(500).json({
      success: false,
      message: 'Failed to retrieve product.',
    });
  }
});

// POST /api/products
// Register a product and its selling units.
router.post('/', managersOnly, async (req, res) => {
  const client = await pool.connect();

  try {
    const {
      product_name,
      barcode,
      sku,
      category_id,
      base_unit_id,
      cost_price = 0,
      selling_price,
      opening_stock = 0,
      reorder_level = 0,
      additional_units = [],
    } = req.body;

    if (!product_name || !product_name.trim()) {
      return res.status(400).json({
        success: false,
        message: 'Product name is required.',
      });
    }

    if (!base_unit_id) {
      return res.status(400).json({
        success: false,
        message: 'Please select a base unit.',
      });
    }

    if (!isNonNegativeNumber(cost_price) ||
        !isNonNegativeNumber(selling_price) ||
        !isNonNegativeNumber(opening_stock) ||
        !isNonNegativeNumber(reorder_level)) {
      return res.status(400).json({
        success: false,
        message: 'Prices, opening stock and reorder level must be zero or greater.',
      });
    }

    if (!Array.isArray(additional_units)) {
      return res.status(400).json({
        success: false,
        message: 'Additional units must be provided as a list.',
      });
    }

    const selectedUnitIds = [String(base_unit_id)];

    for (const unit of additional_units) {
      if (!unit.unit_id ||
          !isPositiveNumber(unit.conversion_factor) ||
          !isNonNegativeNumber(unit.selling_price)) {
        return res.status(400).json({
          success: false,
          message: 'Each additional unit needs a valid unit, conversion factor and selling price.',
        });
      }

      selectedUnitIds.push(String(unit.unit_id));
    }

    if (new Set(selectedUnitIds).size !== selectedUnitIds.length) {
      return res.status(400).json({
        success: false,
        message: 'A unit cannot be selected more than once for the same product.',
      });
    }

    await client.query('BEGIN');

    // Confirm the base unit exists.
    const baseUnit = await client.query(
      'SELECT id FROM units WHERE id = $1',
      [base_unit_id]
    );

    if (baseUnit.rows.length === 0) {
      await client.query('ROLLBACK');
      return res.status(400).json({
        success: false,
        message: 'The selected base unit does not exist.',
      });
    }

    // Confirm the category exists, when supplied.
    if (category_id) {
      const category = await client.query(
        'SELECT id FROM categories WHERE id = $1',
        [category_id]
      );

      if (category.rows.length === 0) {
        await client.query('ROLLBACK');
        return res.status(400).json({
          success: false,
          message: 'The selected category does not exist.',
        });
      }
    }

    // Insert the product.
    const productResult = await client.query(
      `
      INSERT INTO products (
        product_name,
        barcode,
        sku,
        category_id,
        base_unit_id,
        cost_price,
        stock_on_hand,
        reorder_level
      )
      VALUES ($1, $2, $3, $4, $5, $6, $7, $8)
      RETURNING *
      `,
      [
        product_name.trim(),
        barcode || null,
        sku || null,
        category_id || null,
        base_unit_id,
        cost_price,
        opening_stock,
        reorder_level,
      ]
    );

    const product = productResult.rows[0];

    // The base unit always has a conversion factor of 1.
    await client.query(
      `
      INSERT INTO product_units (
        product_id,
        unit_id,
        conversion_factor,
        selling_price,
        is_default
      )
      VALUES ($1, $2, 1, $3, TRUE)
      `,
      [product.id, base_unit_id, selling_price]
    );

    // Insert any additional product units.
    for (const unit of additional_units) {
      const unitExists = await client.query(
        'SELECT id FROM units WHERE id = $1',
        [unit.unit_id]
      );

      if (unitExists.rows.length === 0) {
        throw new Error(`Unit ID ${unit.unit_id} does not exist.`);
      }

      await client.query(
        `
        INSERT INTO product_units (
          product_id,
          unit_id,
          conversion_factor,
          selling_price,
          is_default
        )
        VALUES ($1, $2, $3, $4, FALSE)
        `,
        [
          product.id,
          unit.unit_id,
          unit.conversion_factor,
          unit.selling_price,
        ]
      );
    }

    await client.query('COMMIT');

    res.status(201).json({
      success: true,
      message: 'Product registered successfully.',
      product,
    });
  } catch (error) {
    await client.query('ROLLBACK');

    console.error('Register product error:', error.message);

    res.status(500).json({
      success: false,
      message: 'Failed to register product.',
    });
  } finally {
    client.release();
  }
});

// PUT /api/products/:id
// Update the main product details.
router.put('/:id', managersOnly, async (req, res) => {
  try {
    const {
      product_name,
      barcode,
      sku,
      category_id,
      base_unit_id,
      cost_price,
      reorder_level,
    } = req.body;

    if (!product_name || !product_name.trim() || !base_unit_id) {
      return res.status(400).json({
        success: false,
        message: 'Product name and base unit are required.',
      });
    }

    if (
      !isNonNegativeNumber(cost_price) ||
      !isNonNegativeNumber(reorder_level)
    ) {
      return res.status(400).json({
        success: false,
        message: 'Cost price and reorder level must be zero or greater.',
      });
    }

    const result = await pool.query(
      `
      UPDATE products
      SET
        product_name = $1,
        barcode = $2,
        sku = $3,
        category_id = $4,
        base_unit_id = $5,
        cost_price = $6,
        reorder_level = $7
      WHERE id = $8
      RETURNING *
      `,
      [
        product_name.trim(),
        barcode || null,
        sku || null,
        category_id || null,
        base_unit_id,
        cost_price,
        reorder_level,
        req.params.id,
      ]
    );

    if (result.rows.length === 0) {
      return res.status(404).json({
        success: false,
        message: 'Product not found.',
      });
    }

    res.json({
      success: true,
      message: 'Product updated successfully.',
      product: result.rows[0],
    });
  } catch (error) {
    console.error('Update product error:', error.message);
    res.status(500).json({
      success: false,
      message: 'Failed to update product.',
    });
  }
});

// PATCH /api/products/:id/status
// Activate or deactivate a product.
router.patch('/:id/status', managersOnly, async (req, res) => {
  try {
    const { is_active } = req.body;

    if (typeof is_active !== 'boolean') {
      return res.status(400).json({
        success: false,
        message: 'is_active must be true or false.',
      });
    }

    const result = await pool.query(
      `
      UPDATE products
      SET is_active = $1
      WHERE id = $2
      RETURNING id, product_name, is_active
      `,
      [is_active, req.params.id]
    );

    if (result.rows.length === 0) {
      return res.status(404).json({
        success: false,
        message: 'Product not found.',
      });
    }

    res.json({
      success: true,
      message: 'Product status updated successfully.',
      product: result.rows[0],
    });
  } catch (error) {
    console.error('Update product status error:', error.message);
    res.status(500).json({
      success: false,
      message: 'Failed to update product status.',
    });
  }
});

module.exports = router;