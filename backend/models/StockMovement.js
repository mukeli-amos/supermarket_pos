
const { DataTypes } = require('sequelize');
const sequelize = require('../config/sequelize');

const StockMovement = sequelize.define(
  'StockMovement',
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
    movement_type: {
      type: DataTypes.STRING,
      allowNull: false
    },
    quantity_change: {
      type: DataTypes.DECIMAL,
      allowNull: false
    },
    reference_type: {
      type: DataTypes.STRING,
      allowNull: true
    },
    reference_id: {
      type: DataTypes.BIGINT,
      allowNull: true
    },
    user_id: {
      type: DataTypes.BIGINT,
      allowNull: true
    },
    notes: {
      type: DataTypes.TEXT,
      allowNull: true
    },
    created_at: {
      type: DataTypes.DATE,
      allowNull: false,
      defaultValue: DataTypes.NOW
    },
    batch_id: {
      type: DataTypes.BIGINT,
      allowNull: true
    }
  },
  {
    tableName: 'stock_movements',
    timestamps: false
  }
);

module.exports = StockMovement;

