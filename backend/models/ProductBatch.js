
const { DataTypes } = require('sequelize');
const sequelize = require('../config/sequelize');

const ProductBatch = sequelize.define(
  'ProductBatch',
  {
    id: {
      type: DataTypes.BIGINT,
      primaryKey: true,
      autoIncrement: true
    },
    product_id: {
      type: DataTypes.BIGINT,
      allowNull: false
    },
    purchase_item_id: {
      type: DataTypes.BIGINT,
      allowNull: true
    },
    batch_number: {
      type: DataTypes.STRING,
      allowNull: true
    },
    quantity_received: {
      type: DataTypes.DECIMAL,
      allowNull: false
    },
    quantity_remaining: {
      type: DataTypes.DECIMAL,
      allowNull: false
    },
    cost_per_base_unit: {
      type: DataTypes.DECIMAL,
      allowNull: false,
      defaultValue: 0
    },
    manufacturing_date: {
      type: DataTypes.DATEONLY,
      allowNull: true
    },
    expiry_date: {
      type: DataTypes.DATEONLY,
      allowNull: true
    },
    created_at: {
      type: DataTypes.DATE,
      allowNull: false
    }
  },
  {
    tableName: 'product_batches',
    timestamps: false
  }
);

module.exports = ProductBatch;
