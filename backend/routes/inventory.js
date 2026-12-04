
const express = require('express');
const { Op, fn, col, literal } = require('sequelize');

const {
  sequelize,
  Product,
  Category,
  Unit,
  StockMovement,
  User,
} = require('../models');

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

// ======================================================
// GET /api/inventory
// Retrieve inventory with search, filters and summary.
// ======================================================

router.get('/', async (req, res) => {
  try {
    const { search, stock_status } = req.query;

    const where = {};

    if (search && search.trim()) {
      const term = `%${search.trim()}%`;

      where[Op.or] = [
        { product_name: { [Op.iLike]: term } },
        { sku: { [Op.iLike]: term } },
        { barcode: { [Op.iLike]: term } },
        { '$category.category_name$': { [Op.iLike]: term } },
      ];
    }

    if (stock_status && stock_status !== 'All') {
      if (stock_status === 'out_of_stock') {
        where.stock_on_hand = { [Op.lte]: 0 };
      } else if (stock_status === 'low_stock') {
        where.stock_on_hand = {
          [Op.gt]: 0,
          [Op.lt]: LOW_STOCK_THRESHOLD,
        };
      } else if (stock_status === 'in_stock') {
        where.stock_on_hand = {
          [Op.gte]: LOW_STOCK_THRESHOLD,
        };
      } else {
        return res.status(400).json({
          success: false,
          message: 'Invalid stock status.',
        });
      }
    }

    const products = await Product.findAll({
      where,
      attributes: [
        'id',
        'product_name',
        'sku',
        'barcode',
        'category_id',
        'base_unit_id',
        'cost_price',
        'stock_on_hand',
        'reorder_level',
        'is_active',
      ],
      include: [
        {
          model: Category,
          as: 'category',
          attributes: ['category_name'],
          required: false,
        },
        {
          model: Unit,
          as: 'baseUnit',
          attributes: ['unit_name', 'abbreviation'],
          required: false,
        },
      ],
      order: [['product_name', 'ASC']],
    });

    const inventory = products.map(product => {
      const item = product.toJSON();
      const stock = Number(item.stock_on_hand);

      let status = 'in_stock';

      if (stock <= 0) {
        status = 'out_of_stock';
      } else if (stock < LOW_STOCK_THRESHOLD) {
        status = 'low_stock';
      }

      return {
        id: item.id,
        product_name: item.product_name,
        sku: item.sku,
        barcode: item.barcode,
        category_id: item.category_id,
        category_name:
          item.category?.category_name || 'Uncategorised',
        base_unit_id: item.base_unit_id,
        unit_name: item.baseUnit?.unit_name || 'Unit',
        unit_abbreviation: item.baseUnit?.abbreviation || '',
        cost_price: item.cost_price,
        stock_on_hand: item.stock_on_hand,
        reorder_level: item.reorder_level,
        is_active: item.is_active,
        stock_status: status,
      };
    });

    const summaryResult = await Product.findAll({
      attributes: [
        [fn('COUNT', col('id')), 'total_products'],
        [
          fn(
            'COALESCE',
            fn('SUM', col('stock_on_hand')),
            0
          ),
          'total_stock_units',
        ],
        [
          literal(`
            COUNT(*) FILTER (
              WHERE stock_on_hand > 0
              AND stock_on_hand < ${LOW_STOCK_THRESHOLD}
            )
          `),
          'low_stock_products',
        ],
        [
          literal(`
            COUNT(*) FILTER (
              WHERE stock_on_hand <= 0
            )
          `),
          'out_of_stock_products',
        ],
      ],
      where: { is_active: true },
      raw: true,
    });

    const summary = summaryResult[0];

    return res.json({
      success: true,
      inventory,
      summary: {
        total_products: Number(summary.total_products),
        total_stock_units: Number(summary.total_stock_units),
        low_stock_products: Number(summary.low_stock_products),
        out_of_stock_products: Number(summary.out_of_stock_products),
      },
      total: inventory.length,
    });

  } catch (error) {
    console.error('Get inventory error:', error);

    return res.status(500).json({
      success: false,
      message: 'Failed to retrieve inventory.',
    });
  }
});

// ======================================================
// GET /api/inventory/movements
// Retrieve stock movement history.
// ======================================================

router.get('/movements', async (req, res) => {
  try {
    const { search, movement_type } = req.query;

    const where = {};

    if (search && search.trim()) {
      const term = `%${search.trim()}%`;

      where[Op.or] = [
        { '$product.product_name$': { [Op.iLike]: term } },
        { '$product.sku$': { [Op.iLike]: term } },
        { notes: { [Op.iLike]: term } },
      ];
    }

    if (movement_type && movement_type !== 'All') {
      if (movement_type === 'increase') {
        where.movement_type = 'adjustment';
        where.quantity_change = { [Op.gt]: 0 };
      } else if (movement_type === 'decrease') {
        where.movement_type = 'adjustment';
        where.quantity_change = { [Op.lt]: 0 };
      } else {
        where.movement_type = movement_type;
      }
    }

    const movements = await StockMovement.findAll({
      where,
      attributes: [
        'id',
        'product_id',
        'user_id',
        'movement_type',
        'quantity_change',
        'notes',
        'created_at',
      ],
      include: [
        {
          model: Product,
          as: 'product',
          attributes: ['product_name', 'sku'],
          required: true,
        },
        {
          model: User,
          as: 'user',
          attributes: ['fullname'],
          required: false,
        },
      ],
      order: [
        ['created_at', 'DESC'],
        ['id', 'DESC'],
      ],
      limit: 200,
    });

    const result = movements.map(movement => {
      const item = movement.toJSON();
      const quantityChange = Number(item.quantity_change);

      let type = item.movement_type;

      if (type === 'adjustment') {
        type = quantityChange > 0 ? 'increase' : 'decrease';
      }

      const staffName = item.user?.fullname || null;

      return {
        id: item.id,
        product_id: item.product_id,
        product_name: item.product?.product_name || null,
        sku: item.product?.sku || null,
        user_id: item.user_id,
        staff_name: staffName,
        performed_by: staffName,
        source_movement_type: item.movement_type,
        movement_type: type,
        quantity: Math.abs(quantityChange),
        quantity_change: item.quantity_change,
        reason: item.notes,
        created_at: item.created_at,
      };
    });

    return res.json({
      success: true,
      movements: result,
      total: result.length,
    });

  } catch (error) {
    console.error('Get stock movements error:', error);

    return res.status(500).json({
      success: false,
      message: 'Failed to retrieve stock movement history.',
    });
  }
});

// ======================================================
// POST /api/inventory/adjustments
// Increase or decrease stock safely.
// ======================================================

router.post('/adjustments', managersOnly, async (req, res) => {
  try {
    const {
      product_id,
      movement_type,
      quantity,
      reason,
    } = req.body;

    const productId = Number(product_id);

    if (
      !Number.isSafeInteger(productId) ||
      productId <= 0
    ) {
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

    const adjustmentQuantity = Number(quantity);

    const result = await sequelize.transaction(async transaction => {
      const product = await Product.findByPk(productId, {
        transaction,
        lock: transaction.LOCK.UPDATE,
      });

      if (!product) {
        const error = new Error('Product not found.');
        error.statusCode = 404;
        throw error;
      }

      const previousStock = Number(product.stock_on_hand);

      const signedQuantity =
        movement_type === 'increase'
          ? adjustmentQuantity
          : -adjustmentQuantity;

      const newStock = Number(
        (previousStock + signedQuantity).toFixed(4)
      );

      if (newStock < 0) {
        const error = new Error(
          'Insufficient stock. Stock cannot become negative.'
        );
        error.statusCode = 400;
        throw error;
      }

      await product.update(
        { stock_on_hand: newStock },
        { transaction }
      );

      const movement = await StockMovement.create(
        {
          product_id: product.id,
          user_id: req.user.userId,
          movement_type: 'adjustment',
          quantity_change: signedQuantity,
          notes: reason.trim(),
          created_at: new Date(),
        },
        { transaction }
      );

      return {
        product: {
          id: product.id,
          product_name: product.product_name,
          previous_stock: previousStock,
          new_stock: newStock,
        },
        movement: movement.toJSON(),
      };
    });

    return res.status(201).json({
      success: true,
      message: 'Stock adjusted successfully.',
      product: result.product,
      movement: result.movement,
    });

  } catch (error) {
    console.error('Stock adjustment error:', error);

    return res.status(error.statusCode || 500).json({
      success: false,
      message: error.statusCode
        ? error.message
        : 'Failed to adjust stock.',
    });
  }
});

module.exports = router;


