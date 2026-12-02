
require('dotenv').config();

const express = require('express');
const cors = require('cors');
const pool = require('./config/database');
const inventoryRoutes = require('./routes/inventory');

const authRoutes = require('./routes/auth');
const supplierRoutes = require('./routes/suppliers');
const purchaseRoutes = require('./routes/purchases');
const productRoutes = require('./routes/products');
const salesRoutes = require('./routes/sales');

const app = express();

app.use(cors());
app.use(express.json());

// API routes
app.use('/api/auth', authRoutes);
app.use('/api/suppliers', supplierRoutes);
app.use('/api/purchases', purchaseRoutes);
app.use('/api/products', productRoutes);
app.use('/api/sales', salesRoutes);
app.use('/api/inventory', inventoryRoutes);

// Main API route
app.get('/', (req, res) => {
  res.json({
    success: true,
    message: 'Supermarket POS API is running.',
  });
});

// Database health check
app.get('/api/health', async (req, res) => {
  try {
    const result = await pool.query('SELECT NOW() AS server_time');

    res.json({
      success: true,
      message: 'Database connection successful.',
      database_time: result.rows[0].server_time,
    });
  } catch (error) {
    console.error('Database health error:', error);

    res.status(500).json({
      success: false,
      message: 'Database connection failed.',
    });
  }
});

// 404 handler
app.use((req, res) => {
  res.status(404).json({
    success: false,
    message: `Route not found: ${req.method} ${req.originalUrl}`,
  });
});

// General error handler
app.use((error, req, res, next) => {
  console.error('Server error:', error);

  res.status(500).json({
    success: false,
    message: 'Internal server error.',
  });
});

const PORT = process.env.PORT || 3001;

app.listen(PORT, () => {
  console.log(`Supermarket POS API running on port ${PORT}`);
  console.log('Sales endpoint: POST /api/sales');
});

