
const express = require('express');
const { Op } = require('sequelize');

const {
  sequelize,
  Purchase,
  PurchaseItem,
  Supplier,
  Product,
  ProductUnit,
  Unit,
  StockMovement,
} = require('../models');

const {
  authenticate,
  authorizeRoles,
} = require('../middleware/auth');

const router = express.Router();

router.use(authenticate);
router.use(authorizeRoles('Administrator', 'Manager'));

function validId(id) {
  return Number.isSafeInteger(Number(id)) && Number(id) > 0;
}

// GET /api/purchases
// Retrieve purchases with optional supplier details and item counts.
router.get('/', async (req, res) => {
  try {
    const { search, status } = req.query;

    const where = {};

    if (status && status.trim()) {
      where.purchase_status = status.trim();
    }

    const supplierInclude = {
      model: Supplier,
      as: 'supplier',
      attributes: ['supplier_name'],
      required: false,
    };

    if (search && search.trim()) {
      const searchTerm = `%${search.trim()}%`;

      where[Op.or] = [
        {
          invoice_number: {
            [Op.iLike]: searchTerm,
          },
        },
        {
          notes: {
            [Op.iLike]: searchTerm,
          },
        },
        {
          '$supplier.supplier_name$': {
            [Op.iLike]: searchTerm,
          },
        },
      ];
    }

    const purchases = await Purchase.findAll({
      where,
      attributes: [
        'id',
        'supplier_id',
        'user_id',
        'invoice_number',
        'purchase_date',
        'subtotal',
        'discount',
        'total_amount',
        'purchase_status',
        'notes',
      ],
      include: [
        supplierInclude,
        {
          model: PurchaseItem,
          as: 'items',
          attributes: ['id'],
          required: false,
        },
      ],
      order: [
        ['purchase_date', 'DESC'],
        ['id', 'DESC'],
      ],
    });

    const formattedPurchases = purchases.map((purchase) => {
      const data = purchase.toJSON();

      return {
        id: data.id,
        supplier_id: data.supplier_id,
        supplier_name: data.supplier?.supplier_name ?? 'Not specified',
        user_id: data.user_id,
        invoice_number: data.invoice_number,
        purchase_date: data.purchase_date,
        subtotal: data.subtotal,
        discount: data.discount,
        total_amount: data.total_amount,
        purchase_status: data.purchase_status,
        notes: data.notes,
        item_count: data.items?.length || 0,
      };
    });

    res.json({
      success: true,
      purchases: formattedPurchases,
    });
  } catch (error) {
    console.error('Get purchases error:', error);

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

    const purchase = await Purchase.findByPk(purchaseId, {
      include: [
        {
          model: Supplier,
          as: 'supplier',
          attributes: ['supplier_name', 'phone', 'email'],
          required: false,
        },
        {
          model: PurchaseItem,
          as: 'items',
          include: [
            {
              model: Product,
              as: 'product',
              attributes: ['product_name', 'sku'],
              required: true,
            },
            {
              model: Unit,
              as: 'unit',
              attributes: ['unit_name', 'abbreviation'],
              required: true,
            },
          ],
          required: false,
        },
      ],
    });

    if (!purchase) {
      return res.status(404).json({
        success: false,
        message: 'Purchase not found.',
      });
    }

    const data = purchase.toJSON();

    const formattedPurchase = {
      ...Object.fromEntries(
        Object.entries(data).filter(
          ([key]) => key !== 'supplier' && key !== 'items'
        )
      ),
      supplier_name: data.supplier?.supplier_name ?? 'Not specified',
      supplier_phone: data.supplier?.phone ?? null,
      supplier_email: data.supplier?.email ?? null,
    };

    const items = (data.items || []).map((item) => ({
      id: item.id,
      product_id: item.product_id,
      product_name: item.product?.product_name ?? 'Unknown product',
      sku: item.product?.sku ?? null,
      unit_id: item.unit_id,
      unit_name: item.unit?.unit_name ?? 'Unknown unit',
      abbreviation: item.unit?.abbreviation ?? null,
      quantity: item.quantity,
      conversion_factor: item.conversion_factor,
      base_quantity: item.base_quantity,
      unit_cost: item.unit_cost,
      item_total: item.line_total,
    }));

    res.json({
      success: true,
      purchase: formattedPurchase,
      items,
    });
  } catch (error) {
    console.error('Get purchase details error:', error);

    res.status(500).json({
      success: false,
      message: 'Failed to retrieve purchase details.',
    });
  }
});

// POST /api/purchases
// Create a regular purchase. Supplier remains mandatory.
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

  let purchase;

  try {
    purchase = await sequelize.transaction(async (transaction) => {
      // Confirm supplier exists.
      const supplier = await Supplier.findByPk(supplierId, {
        transaction,
      });

      if (!supplier) {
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

        // Lock product row to prevent concurrent stock updates.
        const product = await Product.findByPk(productId, {
          transaction,
          lock: transaction.LOCK.UPDATE,
        });

        if (!product || !product.is_active) {
          throw new Error(
            `Product ID ${productId} is inactive or does not exist.`
          );
        }

        // Confirm selected unit belongs to this product.
        const productUnit = await ProductUnit.findOne({
          where: {
            product_id: productId,
            unit_id: unitId,
          },
          transaction,
        });

        if (!productUnit) {
          throw new Error(
            `Product ID ${productId} does not support the selected unit.`
          );
        }

        const conversionFactor = Number(
          productUnit.conversion_factor
        );

        if (
          !Number.isFinite(conversionFactor) ||
          conversionFactor <= 0
        ) {
          throw new Error(
            `Invalid unit conversion for ${product.product_name}.`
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
            `Invalid quantity or total for ${product.product_name}.`
          );
        }

        subtotal += lineTotal;

        purchaseItems.push({
          product_id: productId,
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

      let purchaseDate = new Date();

      if (purchase_date) {
        purchaseDate = new Date(purchase_date);

        if (Number.isNaN(purchaseDate.getTime())) {
          throw new Error('Enter a valid purchase date.');
        }
      }

      // Create regular purchase.
      const newPurchase = await Purchase.create(
        {
          supplier_id: supplierId,
          user_id: req.user.userId,
          invoice_number: cleanInvoiceNumber,
          purchase_date: purchaseDate,
          subtotal,
          discount: discountAmount,
          total_amount: totalAmount,
          purchase_status: 'received',
        },
        { transaction }
      );

      // Save purchase items, increase stock and record movements.
      for (const item of purchaseItems) {
        await PurchaseItem.create(
          {
            purchase_id: newPurchase.id,
            ...item,
          },
          { transaction }
        );

        // Increase product stock exactly once.
        await Product.increment('stock_on_hand', {
          by: item.base_quantity,
          where: {
            id: item.product_id,
          },
          transaction,
        });

        // Record stock movement without updating stock again.
        await StockMovement.create(
          {
            product_id: item.product_id,
            movement_type: 'purchase',
            quantity_change: item.base_quantity,
            reference_type: 'purchase',
            reference_id: newPurchase.id,
            user_id: req.user.userId,
            notes: cleanInvoiceNumber
              ? `Purchase invoice ${cleanInvoiceNumber}`
              : `Purchase #${newPurchase.id}`,
          },
          { transaction }
        );
      }

      return newPurchase;
    });

    res.status(201).json({
      success: true,
      message: 'Purchase saved successfully. Inventory stock has been updated.',
      purchase,
    });
  } catch (error) {
    const errorCode = error.original?.code || error.parent?.code;

    console.error('Create purchase error:', error);

    if (
      errorCode === '23505' ||
      error.name === 'SequelizeUniqueConstraintError'
    ) {
      return res.status(409).json({
        success: false,
        message: 'This invoice number already exists.',
      });
    }

    res.status(400).json({
      success: false,
      message: error.message || 'Failed to create purchase.',
    });
  }
});

module.exports = router;

