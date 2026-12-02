

const express = require('express');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');

const pool = require('../config/database');
const { authenticate, authorizeRoles } = require('../middleware/auth');

const router = express.Router();

function createToken(user) {
  return jwt.sign(
    {
      userId: user.id,
      roleId: user.role_id,
      role: user.role_name,
    },
    process.env.JWT_SECRET,
    { expiresIn: '1d' }
  );
}

// Create the first administrator
router.post('/setup/first-admin', async (req, res) => {
  try {
    const { fullname, username, email, password } = req.body;

    if (!fullname || !username || !password) {
      return res.status(400).json({
        message: 'Full name, username and password are required.',
      });
    }

    if (password.length < 8) {
      return res.status(400).json({
        message: 'Password must contain at least 8 characters.',
      });
    }

    const count = await pool.query('SELECT COUNT(*) FROM users');

    if (Number(count.rows[0].count) > 0) {
      return res.status(403).json({
        message: 'An administrator has already been created.',
      });
    }

    const passwordHash = await bcrypt.hash(password, 12);

    const result = await pool.query(
      `INSERT INTO users
       (fullname, username, email, password_hash, role_id)
       VALUES ($1, $2, $3, $4, 1)
       RETURNING id, fullname, username, email, role_id, is_active`,
      [fullname, username, email || null, passwordHash]
    );

    const user = {
      ...result.rows[0],
      role_name: 'Administrator',
    };

    res.status(201).json({
      message: 'Administrator created successfully.',
      token: createToken(user),
      user,
    });
  } catch (error) {
    console.error(error.message);

    res.status(500).json({
      message: 'Could not create administrator.',
    });
  }
});

// Employee login
router.post('/login', async (req, res) => {
  try {
    const { login, password } = req.body;

    if (!login || !password) {
      return res.status(400).json({
        message: 'Username/email and password are required.',
      });
    }

    const result = await pool.query(
      `SELECT
         u.id,
         u.fullname,
         u.username,
         u.email,
         u.password_hash,
         u.role_id,
         u.is_active,
         r.role_name
       FROM users u
       JOIN roles r ON r.id = u.role_id
       WHERE LOWER(u.username) = LOWER($1)
          OR LOWER(u.email) = LOWER($1)
       LIMIT 1`,
      [login]
    );

    if (result.rows.length === 0) {
      return res.status(401).json({
        message: 'Invalid login credentials.',
      });
    }

    const user = result.rows[0];

    const validPassword = await bcrypt.compare(
      password,
      user.password_hash
    );

    if (!validPassword) {
      return res.status(401).json({
        message: 'Invalid login credentials.',
      });
    }

    if (!user.is_active) {
      return res.status(403).json({
        message: 'Your account has been deactivated. Contact the administrator.',
      });
    }

    res.json({
      message: 'Login successful.',
      token: createToken(user),
      user: {
        id: user.id,
        fullname: user.fullname,
        username: user.username,
        email: user.email,
        role_id: user.role_id,
        role: user.role_name,
        is_active: user.is_active,
      },
    });
  } catch (error) {
    console.error(error.message);

    res.status(500).json({
      message: 'Login failed.',
    });
  }
});

// Administrator registers employees
router.post(
  '/register',
  authenticate,
  authorizeRoles('Administrator'),
  async (req, res) => {
    try {
      const { fullname, username, email, password, role_id } = req.body;

      if (!fullname || !username || !password || !role_id) {
        return res.status(400).json({
          message: 'Full name, username, password and role are required.',
        });
      }

      if (password.length < 8) {
        return res.status(400).json({
          message: 'Password must contain at least 8 characters.',
        });
      }

      const role = await pool.query(
        'SELECT id FROM roles WHERE id = $1',
        [role_id]
      );

      if (role.rows.length === 0) {
        return res.status(400).json({
          message: 'Invalid employee role.',
        });
      }

      const passwordHash = await bcrypt.hash(password, 12);

      const result = await pool.query(
        `INSERT INTO users
         (fullname, username, email, password_hash, role_id)
         VALUES ($1, $2, $3, $4, $5)
         RETURNING id, fullname, username, email, role_id, is_active`,
        [fullname, username, email || null, passwordHash, role_id]
      );

      res.status(201).json({
        message: 'Employee registered successfully.',
        user: result.rows[0],
      });
    } catch (error) {
      console.error(error.message);

      if (error.code === '23505') {
        return res.status(409).json({
          message: 'Username or email already exists.',
        });
      }

      res.status(500).json({
        message: 'Employee registration failed.',
      });
    }
  }
);

// Get all registered employees
router.get(
  '/employees',
  authenticate,
  authorizeRoles('Administrator'),
  async (req, res) => {
    try {
      const { search } = req.query;

      const result = await pool.query(
        `SELECT
           u.id,
           u.fullname,
           u.username,
           u.email,
           u.role_id,
           u.is_active,
           r.role_name
         FROM users u
         JOIN roles r ON r.id = u.role_id
         WHERE (
           $1::text IS NULL
           OR u.fullname ILIKE '%' || $1 || '%'
           OR u.username ILIKE '%' || $1 || '%'
           OR u.email ILIKE '%' || $1 || '%'
         )
         ORDER BY u.id DESC`,
        [search?.trim() || null]
      );

      res.json({
        message: 'Employees retrieved successfully.',
        total: result.rows.length,
        employees: result.rows,
      });
    } catch (error) {
      console.error('Employee retrieval error:', error.message);

      res.status(500).json({
        message: 'Could not retrieve employees.',
      });
    }
  }
);

// Edit employee details
router.put(
  '/employees/:id',
  authenticate,
  authorizeRoles('Administrator'),
  async (req, res) => {
    try {
      const employeeId = Number(req.params.id);
      const { fullname, username, email, role_id } = req.body;

      if (!Number.isInteger(employeeId) || employeeId <= 0) {
        return res.status(400).json({
          message: 'Invalid employee ID.',
        });
      }

      if (!fullname?.trim() || !username?.trim() || !role_id) {
        return res.status(400).json({
          message: 'Full name, username and role are required.',
        });
      }

      const role = await pool.query(
        'SELECT id FROM roles WHERE id = $1',
        [role_id]
      );

      if (role.rows.length === 0) {
        return res.status(400).json({
          message: 'Invalid employee role.',
        });
      }

      const result = await pool.query(
        `UPDATE users
         SET fullname = $1,
             username = $2,
             email = $3,
             role_id = $4
         WHERE id = $5
         RETURNING id, fullname, username, email,
                   role_id, is_active`,
        [
          fullname.trim(),
          username.trim(),
          email?.trim() || null,
          role_id,
          employeeId,
        ]
      );

      if (result.rows.length === 0) {
        return res.status(404).json({
          message: 'Employee not found.',
        });
      }

      res.json({
        message: 'Employee details updated successfully.',
        employee: result.rows[0],
      });
    } catch (error) {
      console.error('Employee update error:', error.message);

      if (error.code === '23505') {
        return res.status(409).json({
          message: 'Username or email already exists.',
        });
      }

      res.status(500).json({
        message: 'Could not update employee.',
      });
    }
  }
);

// Activate or deactivate employee
router.patch(
  '/employees/:id/status',
  authenticate,
  authorizeRoles('Administrator'),
  async (req, res) => {
    try {
      const employeeId = Number(req.params.id);
      const { is_active } = req.body;

      if (!Number.isInteger(employeeId) || employeeId <= 0) {
        return res.status(400).json({
          message: 'Invalid employee ID.',
        });
      }

      if (typeof is_active !== 'boolean') {
        return res.status(400).json({
          message: 'is_active must be true or false.',
        });
      }

      if (String(req.user.userId) === String(employeeId) && !is_active) {
        return res.status(403).json({
          message: 'You cannot deactivate your own account.',
        });
      }

      const result = await pool.query(
        `UPDATE users
         SET is_active = $1
         WHERE id = $2
         RETURNING id, fullname, username, is_active`,
        [is_active, employeeId]
      );

      if (result.rows.length === 0) {
        return res.status(404).json({
          message: 'Employee not found.',
        });
      }

      res.json({
        message: is_active
          ? 'Employee account activated successfully.'
          : 'Employee account deactivated successfully.',
        employee: result.rows[0],
      });
    } catch (error) {
      console.error('Employee status update error:', error.message);

      res.status(500).json({
        message: 'Could not update employee status.',
      });
    }
  }
);

// Get currently logged-in employee
router.get('/me', authenticate, async (req, res) => {
  try {
    const result = await pool.query(
      `SELECT
         u.id,
         u.fullname,
         u.username,
         u.email,
         u.role_id,
         u.is_active,
         r.role_name
       FROM users u
       JOIN roles r ON r.id = u.role_id
       WHERE u.id = $1`,
      [req.user.userId]
    );

    if (result.rows.length === 0) {
      return res.status(404).json({
        message: 'Employee not found.',
      });
    }

    res.json({
      user: result.rows[0],
    });
  } catch (error) {
    console.error('Profile retrieval error:', error.message);

    res.status(500).json({
      message: 'Could not retrieve employee details.',
    });
  }
});

module.exports = router;
