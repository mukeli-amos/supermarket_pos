

const express = require('express');
const crypto = require('crypto');
const { Op } = require('sequelize');

const {
  sequelize,
  Sale,
  SaleItem,
  Payment,
  Customer,
  Product,
  ProductUnit,
  Unit,
  StockMovement,
} = require('../models');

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

function buildDateConditions(from, to, column) {
  const conditions = [];

  if (from) {
    if (!/^\d{4}-\d{2}-\d{2}$/.test(from)) {
      throw new Error('Invalid start date. Use YYYY-MM-DD.');
    }

    conditions.push(
      sequelize.where(
        sequelize.fn('DATE', sequelize.col(column)),
        { [Op.gte]: from }
      )
    );
  }

  if (to) {
    if (!/^\d{4}-\d{2}-\d{2}$/.test(to)) {
      throw new Error('Invalid end date. Use YYYY-MM-DD.');
    }

    conditions.push(
      sequelize.where(
        sequelize.fn('DATE', sequelize.col(column)),
        { [Op.lte]: to }
      )
    );
  }

  return conditions;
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

    if (search.trim()) {
      const pattern = `%${search.trim()}%`;

      conditions.push({
        [Op.or]: [
          sequelize.where(
            sequelize.cast(sequelize.col('Sale.id'), 'text'),
            { [Op.iLike]: pattern }
          ),
          sequelize.where(
            sequelize.cast(sequelize.col('Sale.client_sale_id'), 'text'),
            { [Op.iLike]: pattern }
          ),
          sequelize.where(
            sequelize.literal(
              `('SALE-' || LPAD("Sale"."id"::text, 6, '0'))`
            ),
            { [Op.iLike]: pattern }
          ),
        ],
      });
    }

    if (payment_method) {
      if (!['cash', 'mpesa', 'bank_card'].includes(payment_method)) {
        return res.status(400).json({
          success: false,
          message: 'Invalid payment method.',
        });
      }

      conditions.push({
        '$payments.payment_method$': payment_method,
      });
    }

    if (sale_status) {
      if (!['completed', 'voided', 'refunded'].includes(sale_status)) {
        return res.status(400).json({
          success: false,
          message: 'Invalid sale status.',
        });
      }

      conditions.push({ sale_status });
    }

    conditions.push(
      ...buildDateConditions(from, to, 'Sale.created_at')
    );

    const where = conditions.length
      ? { [Op.and]: conditions }
      : {};

    const totalRecords = await Sale.count({
      where,
      include: payment_method
        ? [{
            model: Payment,
            as: 'payments',
            required: true,
            attributes: [],
          }]
        : [],
      distinct: true,
    });

    const sales = await Sale.findAll({
      where,
      attributes: [
        'id',
        'client_sale_id',
        'user_id',
        'customer_id',
        'subtotal',
        'discount',
        'tax_amount',
        'total_amount',
        'sale_status',
        'created_at',
      ],
      include: [{
        model: Payment,
        as: 'payments',
        separate: true,
        limit: 1,
        order: [['id', 'DESC']],
        attributes: [
          'payment_method',
          'payment_status',
          'reference_number',
        ],
      }],
      order: [
        ['created_at', 'DESC'],
        ['id', 'DESC'],
      ],
      limit,
      offset,
    });

    const formattedSales = sales.map(sale => {
      const payment = sale.payments?.[0] || {};

      return {
        id: sale.id,
        client_sale_id: sale.client_sale_id,
        receipt_number: `SALE-${String(sale.id).padStart(6, '0')}`,
        cashier_id: sale.user_id,
        customer_id: sale.customer_id,
        subtotal: sale.subtotal,
        discount: sale.discount,
        tax_amount: sale.tax_amount,
        total_amount: sale.total_amount,
        sale_status: sale.sale_status,
        sale_date: sale.created_at,
        payment_method: payment.payment_method || null,
        payment_status: payment.payment_status || null,
        reference_number: payment.reference_number || null,
      };
    });

    return res.json({
      success: true,
      sales: formattedSales,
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
      message: error.message.startsWith('Invalid')
        ? error.message
        : 'Failed to retrieve sales.',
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

    if (search.trim()) {
      const pattern = `%${search.trim()}%`;

      conditions.push({
        [Op.or]: [
          sequelize.where(
            sequelize.cast(sequelize.col('Payment.id'), 'text'),
            { [Op.iLike]: pattern }
          ),
          sequelize.where(
            sequelize.cast(sequelize.col('Payment.reference_number'), 'text'),
            { [Op.iLike]: pattern }
          ),
          sequelize.where(
            sequelize.cast(sequelize.col('sale.id'), 'text'),
            { [Op.iLike]: pattern }
          ),
          sequelize.where(
            sequelize.literal(
              `('SALE-' || LPAD("sale"."id"::text, 6, '0'))`
            ),
            { [Op.iLike]: pattern }
          ),
        ],
      });
    }

    if (payment_method) {
      if (!['cash', 'mpesa', 'bank_card'].includes(payment_method)) {
        return res.status(400).json({
          success: false,
          message: 'Invalid payment method.',
        });
      }

      conditions.push({ payment_method });
    }

    if (payment_status) {
      if (!['pending', 'successful', 'failed'].includes(payment_status)) {
        return res.status(400).json({
          success: false,
          message: 'Invalid payment status.',
        });
      }

      conditions.push({ payment_status });
    }

    conditions.push(
      ...buildDateConditions(from, to, 'Payment.created_at')
    );

    const where = conditions.length
      ? { [Op.and]: conditions }
      : {};

    const result = await Payment.findAndCountAll({
      where,
      include: [{
        model: Sale,
        as: 'sale',
        required: true,
        attributes: ['id', 'sale_status', 'total_amount'],
      }],
      order: [
        ['created_at', 'DESC'],
        ['id', 'DESC'],
      ],
      limit,
      offset,
      distinct: true,
    });

    const totalRecords = result.count;

    const transactions = result.rows.map(payment => ({
      transaction_id: payment.id,
      sale_id: payment.sale_id,
      receipt_number:
        `SALE-${String(payment.sale.id).padStart(6, '0')}`,
      payment_method: payment.payment_method,
      amount: payment.amount,
      reference_number: payment.reference_number,
      payment_status: payment.payment_status,
      transaction_date: payment.created_at,
      sale_status: payment.sale.sale_status,
      total_amount: payment.sale.total_amount,
    }));

    return res.json({
      success: true,
      transactions,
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
      message: error.message.startsWith('Invalid')
        ? error.message
        : 'Failed to retrieve payment transactions.',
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

    const sale = await Sale.findByPk(saleId, {
      include: [
        {
          model: SaleItem,
          as: 'items',
          include: [
            {
              model: Product,
              as: 'product',
              attributes: ['product_name'],
            },
            {
              model: Unit,
              as: 'unit',
              attributes: ['unit_name'],
            },
          ],
        },
        {
          model: Payment,
          as: 'payments',
        },
      ],
    });

    if (!sale) {
      return res.status(404).json({
        success: false,
        message: 'Sale not found.',
      });
    }

    const items = sale.items.map(item => ({
      id: item.id,
      product_id: item.product_id,
      product_name: item.product?.product_name || null,
      unit_id: item.unit_id,
      unit_name: item.unit?.unit_name || null,
      quantity: item.quantity,
      conversion_factor: item.conversion_factor,
      base_quantity: item.base_quantity,
      unit_price: item.unit_price,
      cost_price: item.cost_price,
      discount: item.discount,
      line_total: item.line_total,
    }));

    const payments = sale.payments.map(payment => ({
      id: payment.id,
      payment_method: payment.payment_method,
      amount: payment.amount,
      reference_number: payment.reference_number,
      payment_status: payment.payment_status,
      created_at: payment.created_at,
    }));

    const saleData = sale.toJSON();

    const receipt = {
      receipt_number: `SALE-${String(sale.id).padStart(6, '0')}`,
      sale_id: sale.id,
      sale_date: sale.created_at,
      cashier_id: sale.user_id,
      customer_id: sale.customer_id,
      items,
      subtotal: sale.subtotal,
      discount: sale.discount,
      tax_amount: sale.tax_amount,
      total_amount: sale.total_amount,
      sale_status: sale.sale_status,
      payments,
    };

    return res.json({
      success: true,
      sale: {
        ...saleData,
        receipt_number: receipt.receipt_number,
      },
      receipt,
      items,
      payments,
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

  if (
    customer_id !== null &&
    (!Number.isSafeInteger(Number(customer_id)) || Number(customer_id) <= 0)
  ) {
    return res.status(400).json({
      success: false,
      message: 'Invalid customer.',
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

  let transaction;

  try {
    transaction = await sequelize.transaction();

    const productIds = [
      ...new Set(normalizedItems.map(item => item.product_id)),
    ].sort((a, b) => a - b);

    const productsResult = await Product.findAll({
      where: {
        id: { [Op.in]: productIds },
      },
      order: [['id', 'ASC']],
      transaction,
      lock: transaction.LOCK.UPDATE,
    });

    const products = new Map(
      productsResult.map(product => [Number(product.id), product])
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

      const productUnit = await ProductUnit.findOne({
        where: {
          product_id: item.product_id,
          unit_id: item.unit_id,
        },
        include: [{
          model: Unit,
          as: 'unit',
          attributes: ['unit_name'],
        }],
        transaction,
      });

      if (!productUnit) {
        throw new Error(
          `${product.product_name} does not support this selling unit.`
        );
      }

      const factor = Number(productUnit.conversion_factor);
      const price = Number(productUnit.selling_price);
      const cost = Number(product.cost_price);

      if (!positive(factor) || !nonNegative(price)) {
        throw new Error(`Invalid price or unit for ${product.product_name}.`);
      }

      const baseQuantity = Number(
        (item.quantity * factor).toFixed(4)
      );

      const gross = Number(
        (item.quantity * price).toFixed(2)
      );

      if (item.discount > gross) {
        throw new Error(`Discount exceeds ${product.product_name}'s value.`);
      }

      const lineTotal = Number(
        (gross - item.discount).toFixed(2)
      );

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
        unit_name: productUnit.unit?.unit_name || null,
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

    const saleClientId = client_sale_id || crypto.randomUUID();

    if (
      typeof saleClientId !== 'string' ||
      !/^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(saleClientId)
    ) {
      throw new Error('Invalid client sale ID.');
    }

    const paymentStatus =
      payment_method === 'mpesa' ? 'pending' : 'successful';

    const sale = await Sale.create({
      client_sale_id: saleClientId,
      user_id: req.user.userId,
      customer_id: customer_id || null,
      subtotal,
      discount: totalDiscount,
      tax_amount: tax,
      total_amount: totalAmount,
      sale_status: 'completed',
      created_at: new Date(),
    }, { transaction });

    await SaleItem.bulkCreate(
      preparedItems.map(item => ({
        sale_id: sale.id,
        product_id: item.product_id,
        unit_id: item.unit_id,
        quantity: item.quantity,
        conversion_factor: item.conversion_factor,
        base_quantity: item.base_quantity,
        unit_price: item.unit_price,
        cost_price: item.cost_price,
        discount: item.discount,
        line_total: item.line_total,
      })),
      { transaction }
    );

    for (const [productId, required] of requiredStock) {
      const product = products.get(productId);

      await product.decrement('stock_on_hand', {
        by: required,
        transaction,
      });

      await StockMovement.create({
        product_id: productId,
        movement_type: 'sale',
        quantity_change: -required,
        reference_type: 'sale',
        reference_id: sale.id,
        user_id: req.user.userId,
        notes: `Stock deducted for receipt SALE-${String(sale.id).padStart(6, '0')}`,
        created_at: new Date(),
      }, { transaction });
    }

    const payment = await Payment.create({
      sale_id: sale.id,
      payment_method,
      amount: totalAmount,
      reference_number: reference_number?.trim() || null,
      payment_status: paymentStatus,
      created_at: new Date(),
    }, { transaction });

    await transaction.commit();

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
    if (transaction && !transaction.finished) {
      await transaction.rollback();
    }

    console.error('Create sale error:', error);

    const errorCode = error.original?.code || error.parent?.code;

    if (
      error.name === 'SequelizeUniqueConstraintError' ||
      errorCode === '23505'
    ) {
      return res.status(409).json({
        success: false,
        message: 'This sale has already been submitted.',
      });
    }

    return res.status(400).json({
      success: false,
      message: error.message || 'Failed to complete sale.',
    });
  }
});

module.exports = router;
