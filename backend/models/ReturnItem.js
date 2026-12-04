
const { DataTypes } = require('sequelize');
const sequelize = require('../config/sequelize');

const ReturnItem = sequelize.define(
  'ReturnItem',
  {
    id: {
      type: DataTypes.BIGINT,
      primaryKey: true,
      autoIncrement: true
    },
    return_id: {
      type: DataTypes.BIGINT,
      allowNull: false
    },
    sale_item_id: {
      type: DataTypes.BIGINT,
      allowNull: false
    },
    product_id: {
      type: DataTypes.BIGINT,
      allowNull: false
    },
    quantity: {
      type: DataTypes.DECIMAL,
      allowNull: false
    },
    unit_price: {
      type: DataTypes.DECIMAL,
      allowNull: false
    },
    line_total: {
      type: DataTypes.DECIMAL,
      allowNull: false
    }
  },
  {
    tableName: 'return_items',
    timestamps: false
  }
);

module.exports = ReturnItem;
