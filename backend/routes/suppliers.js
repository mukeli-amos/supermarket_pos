

const express = require('express');
const { Op } = require('sequelize');

const { Supplier } = require('../models');
const {
  authenticate,
  authorizeRoles,
} = require('../middleware/auth');

const router = express.Router();

function validId(id) {
  return Number.isInteger(Number(id)) && Number(id) > 0;
}

// GET all suppliers with optional search
router.get(
  '/',
  authenticate,
  authorizeRoles('Administrator', 'Manager'),
  async (req, res) => {
    try {
      const search = req.query.search?.trim();

      const where = {};

      if (search) {
        where[Op.or] = [
          { supplier_name: { [Op.iLike]: `%${search}%` } },
          { contact_person: { [Op.iLike]: `%${search}%` } },
          { phone: { [Op.iLike]: `%${search}%` } },
          { email: { [Op.iLike]: `%${search}%` } },
        ];
      }

      const suppliers = await Supplier.findAll({
        where,
        order: [['id', 'DESC']],
      });

      res.json({
        success: true,
        message: 'Suppliers retrieved successfully.',
        total: suppliers.length,
        suppliers,
      });
    } catch (error) {
      console.error('Supplier retrieval error:', error.message);

      res.status(500).json({
        success: false,
        message: 'Could not retrieve suppliers.',
      });
    }
  }
);

// GET one supplier by ID
router.get(
  '/:id',
  authenticate,
  authorizeRoles('Administrator', 'Manager'),
  async (req, res) => {
    try {
      if (!validId(req.params.id)) {
        return res.status(400).json({
          message: 'Invalid supplier ID.',
        });
      }

      const supplier = await Supplier.findByPk(req.params.id);

      if (!supplier) {
        return res.status(404).json({
          message: 'Supplier not found.',
        });
      }

      res.json({
        message: 'Supplier retrieved successfully.',
        supplier,
      });
    } catch (error) {
      console.error('Supplier details error:', error.message);

      res.status(500).json({
        message: 'Could not retrieve supplier details.',
      });
    }
  }
);

// POST register a supplier
router.post(
  '/',
  authenticate,
 authorizeRoles('Administrator', 'Manager'),
  async (req, res) => {
    try {
      const {
        supplier_name,
        contact_person,
        phone,
        email,
        tax_pin,
        address,
        notes,
      } = req.body;

      if (!supplier_name?.trim()) {
        return res.status(400).json({
          message: 'Supplier name is required.',
        });
      }

      const supplier = await Supplier.create({
        supplier_name: supplier_name.trim(),
        contact_person: contact_person?.trim() || null,
        phone: phone?.trim() || null,
        email: email?.trim() || null,
        tax_pin: tax_pin?.trim() || null,
        address: address?.trim() || null,
        notes: notes?.trim() || null,
      });

      res.status(201).json({
        message: 'Supplier registered successfully.',
        supplier,
      });
    } catch (error) {
      console.error('Supplier registration error:', error.message);

      res.status(500).json({
        message: 'Could not register supplier.',
      });
    }
  }
);

// PUT update supplier details
router.put(
  '/:id',
  authenticate,
  authorizeRoles('Administrator'),
  async (req, res) => {
    try {
      if (!validId(req.params.id)) {
        return res.status(400).json({
          message: 'Invalid supplier ID.',
        });
      }

      const {
        supplier_name,
        contact_person,
        phone,
        email,
        tax_pin,
        address,
        notes,
      } = req.body;

      if (!supplier_name?.trim()) {
        return res.status(400).json({
          message: 'Supplier name is required.',
        });
      }

      const supplier = await Supplier.findByPk(req.params.id);

      if (!supplier) {
        return res.status(404).json({
          message: 'Supplier not found.',
        });
      }

      await supplier.update({
        supplier_name: supplier_name.trim(),
        contact_person: contact_person?.trim() || null,
        phone: phone?.trim() || null,
        email: email?.trim() || null,
        tax_pin: tax_pin?.trim() || null,
        address: address?.trim() || null,
        notes: notes?.trim() || null,
        updated_at: new Date(),
      });

      res.json({
        message: 'Supplier updated successfully.',
        supplier,
      });
    } catch (error) {
      console.error('Supplier update error:', error.message);

      res.status(500).json({
        message: 'Could not update supplier.',
      });
    }
  }
);

// PATCH activate or deactivate supplier
router.patch(
  '/:id/status',
  authenticate,
  authorizeRoles('Administrator'),
  async (req, res) => {
    try {
      if (!validId(req.params.id)) {
        return res.status(400).json({
          message: 'Invalid supplier ID.',
        });
      }

      const { is_active } = req.body;

      if (typeof is_active !== 'boolean') {
        return res.status(400).json({
          message: 'is_active must be true or false.',
        });
      }

      const supplier = await Supplier.findByPk(req.params.id);

      if (!supplier) {
        return res.status(404).json({
          message: 'Supplier not found.',
        });
      }

      await supplier.update({
        is_active,
        updated_at: new Date(),
      });

      res.json({
        message: is_active
          ? 'Supplier activated successfully.'
          : 'Supplier deactivated successfully.',
        supplier: {
          id: supplier.id,
          supplier_name: supplier.supplier_name,
          is_active: supplier.is_active,
        },
      });
    } catch (error) {
      console.error('Supplier status error:', error.message);

      res.status(500).json({
        message: 'Could not update supplier status.',
      });
    }
  }
);

module.exports = router;
