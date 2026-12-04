
const { DataTypes } = require('sequelize');
const sequelize = require('../config/sequelize');

const ProductUnit = sequelize.define(
  'ProductUnit',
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

    unit_id: {
      type: DataTypes.BIGINT,
      allowNull: false
    },

    conversion_factor: {
      type: DataTypes.DECIMAL,
      allowNull: false
    },

    selling_price: {
      type: DataTypes.DECIMAL,
      allowNull: false
    },

    is_default: {
      type: DataTypes.BOOLEAN,
      allowNull: false,
      defaultValue: false
    }
  },
  {
    tableName: 'product_units',
    timestamps: false
  }
);

module.exports = ProductUnit;

