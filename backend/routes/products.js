
const express = require('express');
const { Op } = require('sequelize');

const {
  Product,
  Category,
  Unit,
  ProductUnit,
  Purchase,
  PurchaseItem,
  StockMovement,
  Supplier,
  sequelize
} = require('../models');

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

// Convert Sequelize product data into the existing API response format.
function formatProduct(product) {
  const data = product.get({ plain: true });

  const {
    category,
    baseUnit,
    productUnits,
    ...productData
  } = data;

  return {
    ...productData,
    category_name: category?.category_name ?? null,
    base_unit_name: baseUnit?.unit_name ?? null,
    base_unit_abbreviation: baseUnit?.abbreviation ?? null,
    selling_units: (productUnits || [])
      .map((item) => ({
        id: item.id,
        unit_id: item.unit_id,
        unit_name: item.unit?.unit_name ?? null,
        abbreviation: item.unit?.abbreviation ?? null,
        conversion_factor: item.conversion_factor,
        selling_price: item.selling_price,
        is_default: item.is_default
      }))
      .sort((a, b) => {
        if (a.is_default !== b.is_default) {
          return Number(b.is_default) - Number(a.is_default);
        }

        return (a.unit_name || '').localeCompare(b.unit_name || '');
      })
  };
}

const productIncludes = [
  {
    model: Category,
    as: 'category',
    attributes: ['id', 'category_name'],
    required: false
  },
  {
    model: Unit,
    as: 'baseUnit',
    attributes: ['id', 'unit_name', 'abbreviation'],
    required: false
  },
  {
    model: ProductUnit,
    as: 'productUnits',
    attributes: [
      'id',
      'product_id',
      'unit_id',
      'conversion_factor',
      'selling_price',
      'is_default'
    ],
    required: false,
    include: [
      {
        model: Unit,
        as: 'unit',
        attributes: ['id', 'unit_name', 'abbreviation'],
        required: true
      }
    ]
  }
];

// GET /api/products/categories
router.get('/categories', async (req, res) => {
  try {
    const categories = await Category.findAll({
      attributes: ['id', 'category_name', 'description'],
      order: [['category_name', 'ASC']]
    });

    res.json({
      success: true,
      categories
    });

  } catch (error) {
    console.error('Get categories error:', error.message);

    res.status(500).json({
      success: false,
      message: 'Failed to retrieve categories.'
    });
  }
});

// POST /api/products/categories
router.post('/categories', managersOnly, async (req, res) => {
  try {
    const { category_name, description } = req.body;

    if (!category_name || !category_name.trim()) {
      return res.status(400).json({
        success: false,
        message: 'Category name is required.'
      });
    }

    const category = await Category.create({
      category_name: category_name.trim(),
      description: description || null
    });

    res.status(201).json({
      success: true,
      message: 'Category created successfully.',
      category
    });

  } catch (error) {
    console.error('Create category error:', error.message);

    res.status(500).json({
      success: false,
      message: 'Failed to create category.'
    });
  }
});

// GET /api/products/units
router.get('/units', async (req, res) => {
  try {
    const units = await Unit.findAll({
      attributes: ['id', 'unit_name', 'abbreviation', 'unit_type'],
      order: [['unit_name', 'ASC']]
    });

    res.json({
      success: true,
      units
    });

  } catch (error) {
    console.error('Get units error:', error.message);

    res.status(500).json({
      success: false,
      message: 'Failed to retrieve units.'
    });
  }
});

// GET /api/products
router.get('/', async (req, res) => {
  try {
    const { search } = req.query;

    const where = {};

    if (search && search.trim()) {
      const searchTerm = `%${search.trim()}%`;

      where[Op.or] = [
        { product_name: { [Op.iLike]: searchTerm } },
        { barcode: { [Op.iLike]: searchTerm } },
        { sku: { [Op.iLike]: searchTerm } }
      ];
    }

    const products = await Product.findAll({
      where,
      include: productIncludes,
      order: [['product_name', 'ASC']]
    });

    res.json({
      success: true,
      products: products.map(formatProduct)
    });

  } catch (error) {
    console.error('Get products error:', error.message);

    res.status(500).json({
      success: false,
      message: 'Failed to retrieve products.'
    });
  }
});

// GET /api/products/:id
router.get('/:id', async (req, res) => {
  try {
    const product = await Product.findByPk(req.params.id, {
      include: productIncludes
    });

    if (!product) {
      return res.status(404).json({
        success: false,
        message: 'Product not found.'
      });
    }

    const formatted = formatProduct(product);

    res.json({
      success: true,
      product: formatted
    });

  } catch (error) {
    console.error('Get product error:', error.message);

    res.status(500).json({
      success: false,
      message: 'Failed to retrieve product.'
    });
  }
});

// POST /api/products
// Register product, selling units and opening stock as a normal purchase.
router.post('/', managersOnly, async (req, res) => {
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
      opening_supplier_id = null,
      reorder_level = 0,
      additional_units = []
    } = req.body;

    if (!product_name || !product_name.trim()) {
      return res.status(400).json({
        success: false,
        message: 'Product name is required.'
      });
    }

    if (!base_unit_id) {
      return res.status(400).json({
        success: false,
        message: 'Please select a base unit.'
      });
    }

    if (
      !isNonNegativeNumber(cost_price) ||
      !isNonNegativeNumber(selling_price) ||
      !isNonNegativeNumber(opening_stock) ||
      !isNonNegativeNumber(reorder_level)
    ) {
      return res.status(400).json({
        success: false,
        message: 'Prices, opening stock and reorder level must be zero or greater.'
      });
    }

    if (!Array.isArray(additional_units)) {
      return res.status(400).json({
        success: false,
        message: 'Additional units must be provided as a list.'
      });
    }

    const openingStock = Number(opening_stock);
    const costPrice = Number(cost_price);

    const selectedUnitIds = [String(base_unit_id)];

    for (const unit of additional_units) {
      if (
        !unit.unit_id ||
        !isPositiveNumber(unit.conversion_factor) ||
        !isNonNegativeNumber(unit.selling_price)
      ) {
        return res.status(400).json({
          success: false,
          message: 'Each additional unit needs a valid unit, conversion factor and selling price.'
        });
      }

      selectedUnitIds.push(String(unit.unit_id));
    }

    if (new Set(selectedUnitIds).size !== selectedUnitIds.length) {
      return res.status(400).json({
        success: false,
        message: 'A unit cannot be selected more than once for the same product.'
      });
    }

    const product = await sequelize.transaction(async (transaction) => {

      // Validate base unit.
      const baseUnit = await Unit.findByPk(base_unit_id, {
        transaction
      });

      if (!baseUnit) {
        const error = new Error(
          'The selected base unit does not exist.'
        );
        error.status = 400;
        throw error;
      }

      // Validate category.
      if (category_id) {
        const category = await Category.findByPk(category_id, {
          transaction
        });

        if (!category) {
          const error = new Error(
            'The selected category does not exist.'
          );
          error.status = 400;
          throw error;
        }
      }

      // Validate optional opening stock supplier.
      if (opening_supplier_id) {
        const supplier = await Supplier.findByPk(opening_supplier_id, {
          transaction
        });

        if (!supplier) {
          const error = new Error(
            'The selected supplier does not exist.'
          );
          error.status = 400;
          throw error;
        }
      }

      // Create product with zero stock initially.
      const newProduct = await Product.create({
        product_name: product_name.trim(),
        barcode: barcode || null,
        sku: sku || null,
        category_id: category_id || null,
        base_unit_id,
        cost_price: costPrice,
        stock_on_hand: 0,
        reorder_level
      }, {
        transaction
      });

      // Create default base unit.
      await ProductUnit.create({
        product_id: newProduct.id,
        unit_id: base_unit_id,
        conversion_factor: 1,
        selling_price,
        is_default: true
      }, {
        transaction
      });

      // Create additional selling units.
      for (const unit of additional_units) {
        const unitExists = await Unit.findByPk(unit.unit_id, {
          transaction
        });

        if (!unitExists) {
          const error = new Error(
            `Unit ID ${unit.unit_id} does not exist.`
          );
          error.status = 400;
          throw error;
        }

        await ProductUnit.create({
          product_id: newProduct.id,
          unit_id: unit.unit_id,
          conversion_factor: unit.conversion_factor,
          selling_price: unit.selling_price,
          is_default: false
        }, {
          transaction
        });
      }

      // Record opening stock as a normal purchase.
      if (openingStock > 0) {
        if (!req.user?.userId) {
          const error = new Error(
            'Unable to identify the logged-in user.'
          );
          error.status = 401;
          throw error;
        }

        const openingValue = openingStock * costPrice;

        const purchase = await Purchase.create({
          supplier_id: opening_supplier_id || null,
          user_id: req.user.userId,
          invoice_number: null,
          purchase_date: new Date(),
          created_at: new Date(),
          subtotal: openingValue,
          discount: 0,
          total_amount: openingValue,
          purchase_status: 'received',
          notes: 'Opening stock'
        }, {
          transaction
        });

        // Record purchased product quantity.
        await PurchaseItem.create({
          purchase_id: purchase.id,
          product_id: newProduct.id,
          unit_id: base_unit_id,
          quantity: openingStock,
          conversion_factor: 1,
          base_quantity: openingStock,
          unit_cost: costPrice,
          line_total: openingValue
        }, {
          transaction
        });

        // Increase product stock exactly once.
        await newProduct.update({
          stock_on_hand: openingStock
        }, {
          transaction
        });

        // Record stock movement linked to the purchase.
        await StockMovement.create({
          product_id: newProduct.id,
          movement_type: 'purchase',
          quantity_change: openingStock,
          reference_type: 'purchase',
          reference_id: purchase.id,
          user_id: req.user.userId,
          notes: 'Opening stock'
        }, {
          transaction
        });
      }

      return newProduct;
    });

    res.status(201).json({
      success: true,
      message: openingStock > 0
        ? 'Product registered and opening stock recorded as a purchase.'
        : 'Product registered successfully.',
      product
    });

  } catch (error) {
    console.error('Register product error:', error);

    res.status(error.status || 500).json({
      success: false,
      message: error.status
        ? error.message
        : 'Failed to register product.'
    });
  }
});

// PUT /api/products/:id
router.put('/:id', managersOnly, async (req, res) => {
  try {
    const {
      product_name,
      barcode,
      sku,
      category_id,
      base_unit_id,
      cost_price,
      reorder_level
    } = req.body;

    if (!product_name || !product_name.trim() || !base_unit_id) {
      return res.status(400).json({
        success: false,
        message: 'Product name and base unit are required.'
      });
    }

    if (
      !isNonNegativeNumber(cost_price) ||
      !isNonNegativeNumber(reorder_level)
    ) {
      return res.status(400).json({
        success: false,
        message: 'Cost price and reorder level must be zero or greater.'
      });
    }

    const product = await Product.findByPk(req.params.id);

    if (!product) {
      return res.status(404).json({
        success: false,
        message: 'Product not found.'
      });
    }

    const baseUnit = await Unit.findByPk(base_unit_id);

    if (!baseUnit) {
      return res.status(400).json({
        success: false,
        message: 'The selected base unit does not exist.'
      });
    }

    if (category_id) {
      const category = await Category.findByPk(category_id);

      if (!category) {
        return res.status(400).json({
          success: false,
          message: 'The selected category does not exist.'
        });
      }
    }

    await product.update({
      product_name: product_name.trim(),
      barcode: barcode || null,
      sku: sku || null,
      category_id: category_id || null,
      base_unit_id,
      cost_price,
      reorder_level
    });

    res.json({
      success: true,
      message: 'Product updated successfully.',
      product
    });

  } catch (error) {
    console.error('Update product error:', error.message);

    res.status(500).json({
      success: false,
      message: 'Failed to update product.'
    });
  }
});

// PATCH /api/products/:id/status
router.patch('/:id/status', managersOnly, async (req, res) => {
  try {
    const { is_active } = req.body;

    if (typeof is_active !== 'boolean') {
      return res.status(400).json({
        success: false,
        message: 'is_active must be true or false.'
      });
    }

    const product = await Product.findByPk(req.params.id);

    if (!product) {
      return res.status(404).json({
        success: false,
        message: 'Product not found.'
      });
    }

    await product.update({ is_active });

    res.json({
      success: true,
      message: 'Product status updated successfully.',
      product: {
        id: product.id,
        product_name: product.product_name,
        is_active: product.is_active
      }
    });

  } catch (error) {
    console.error('Update product status error:', error.message);

    res.status(500).json({
      success: false,
      message: 'Failed to update product status.'
    });
  }
});

module.exports = router;

