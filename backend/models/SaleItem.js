
const { DataTypes } = require('sequelize');
const sequelize = require('../config/sequelize');

const SaleItem = sequelize.define(
  'SaleItem',
  {
    id: {
      type: DataTypes.BIGINT,
      primaryKey: true,
      autoIncrement: true
    },
    sale_id: {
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
    unit_price: {
      type: DataTypes.DECIMAL,
      allowNull: false
    },
    cost_price: {
      type: DataTypes.DECIMAL,
      allowNull: false
    },
    discount: {
      type: DataTypes.DECIMAL,
      allowNull: false,
      defaultValue: 0
    },
    line_total: {
      type: DataTypes.DECIMAL,
      allowNull: false
    }
  },
  {
    tableName: 'sale_items',
    timestamps: false
  }
);

module.exports = SaleItem;
