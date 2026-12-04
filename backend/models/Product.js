
const { DataTypes } = require('sequelize');
const sequelize = require('../config/sequelize');

const Product = sequelize.define(
  'Product',
  {
    id: {
      type: DataTypes.BIGINT,
      primaryKey: true,
      autoIncrement: true
    },

    product_name: {
      type: DataTypes.STRING,
      allowNull: false
    },

    barcode: {
      type: DataTypes.STRING,
      allowNull: true
    },

    sku: {
      type: DataTypes.STRING,
      allowNull: true
    },

    category_id: {
      type: DataTypes.BIGINT,
      allowNull: true
    },

    base_unit_id: {
      type: DataTypes.BIGINT,
      allowNull: false
    },

    cost_price: {
      type: DataTypes.DECIMAL,
      allowNull: false,
      defaultValue: 0
    },

    stock_on_hand: {
      type: DataTypes.DECIMAL,
      allowNull: false,
      defaultValue: 0
    },

    reorder_level: {
      type: DataTypes.DECIMAL,
      allowNull: false,
      defaultValue: 0
    },

    is_active: {
      type: DataTypes.BOOLEAN,
      allowNull: false,
      defaultValue: true
    },

    created_at: {
      type: DataTypes.DATE,
      allowNull: false,
      defaultValue: DataTypes.NOW
    }
  },
  {
    tableName: 'products',
    timestamps: false
  }
);

module.exports = Product;

