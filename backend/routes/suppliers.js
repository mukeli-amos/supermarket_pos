
const express = require('express');

const pool = require('../config/database');
const { authenticate, authorizeRoles } = require('../middleware/auth');

const router = express.Router();

// Validate supplier ID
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
      const search = req.query.search?.trim() || null;

      const result = await pool.query(
        `SELECT
           id,
           supplier_name,
           contact_person,
           phone,
           email,
           tax_pin,
           address,
           notes,
           created_at
         FROM suppliers
         WHERE (
           $1::text IS NULL
           OR supplier_name ILIKE '%' || $1 || '%'
           OR contact_person ILIKE '%' || $1 || '%'
           OR phone ILIKE '%' || $1 || '%'
           OR email ILIKE '%' || $1 || '%'
         )
         ORDER BY id DESC`,
        [search]
      );

      res.json({
        success: true,
        message: 'Suppliers retrieved successfully.',
        total: result.rows.length,
        suppliers: result.rows,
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

      const result = await pool.query(
        `SELECT *
         FROM suppliers
         WHERE id = $1`,
        [req.params.id]
      );

      if (result.rows.length === 0) {
        return res.status(404).json({
          message: 'Supplier not found.',
        });
      }

      res.json({
        message: 'Supplier retrieved successfully.',
        supplier: result.rows[0],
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
  authorizeRoles('Administrator'),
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

      const result = await pool.query(
        `INSERT INTO suppliers (
           supplier_name,
           contact_person,
           phone,
           email,
           tax_pin,
           address,
           notes
         )
         VALUES ($1, $2, $3, $4, $5, $6, $7)
         RETURNING *`,
        [
          supplier_name.trim(),
          contact_person?.trim() || null,
          phone?.trim() || null,
          email?.trim() || null,
          tax_pin?.trim() || null,
          address?.trim() || null,
          notes?.trim() || null,
        ]
      );

      res.status(201).json({
        message: 'Supplier registered successfully.',
        supplier: result.rows[0],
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

      const result = await pool.query(
        `UPDATE suppliers
         SET supplier_name = $1,
             contact_person = $2,
             phone = $3,
             email = $4,
             tax_pin = $5,
             address = $6,
             notes = $7,
             updated_at = CURRENT_TIMESTAMP
         WHERE id = $8
         RETURNING *`,
        [
          supplier_name.trim(),
          contact_person?.trim() || null,
          phone?.trim() || null,
          email?.trim() || null,
          tax_pin?.trim() || null,
          address?.trim() || null,
          notes?.trim() || null,
          req.params.id,
        ]
      );

      if (result.rows.length === 0) {
        return res.status(404).json({
          message: 'Supplier not found.',
        });
      }

      res.json({
        message: 'Supplier updated successfully.',
        supplier: result.rows[0],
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

      const result = await pool.query(
        `UPDATE suppliers
         SET is_active = $1,
             updated_at = CURRENT_TIMESTAMP
         WHERE id = $2
         RETURNING id, supplier_name, is_active`,
        [is_active, req.params.id]
      );

      if (result.rows.length === 0) {
        return res.status(404).json({
          message: 'Supplier not found.',
        });
      }

      res.json({
        message: is_active
          ? 'Supplier activated successfully.'
          : 'Supplier deactivated successfully.',
        supplier: result.rows[0],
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
