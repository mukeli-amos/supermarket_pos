
const { DataTypes } = require('sequelize');
const sequelize = require('../config/sequelize');

const PurchaseItem = sequelize.define(
  'PurchaseItem',
  {
    id: {
      type: DataTypes.BIGINT,
      primaryKey: true,
      autoIncrement: true
    },
    purchase_id: {
      type: DataTypes.BIGINT,
      allowNull: false
    },
    product_id: {
      type: DataTypes.BIGINT,
      allowNull: false
    },
    unit_id: {
      type: DataTypes.BIGINT,
      allowNull: false
    },
    quantity: {
      type: DataTypes.DECIMAL,
      allowNull: false
    },
    conversion_factor: {
      type: DataTypes.DECIMAL,
      allowNull: false
    },
    base_quantity: {
      type: DataTypes.DECIMAL,
      allowNull: false
    },
    unit_cost: {
      type: DataTypes.DECIMAL,
      allowNull: false
    },
    line_total: {
      type: DataTypes.DECIMAL,
      allowNull: false
    }
  },
  {
    tableName: 'purchase_items',
    timestamps: false
  }
);

module.exports = PurchaseItem;
