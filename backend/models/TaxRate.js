
const { DataTypes } = require('sequelize');
const sequelize = require('../config/sequelize');

const TaxRate = sequelize.define(
  'TaxRate',
  {
    id: {
      type: DataTypes.BIGINT,
      primaryKey: true,
      autoIncrement: true
    },
    tax_name: {
      type: DataTypes.STRING,
      allowNull: false
    },
    tax_rate: {
      type: DataTypes.DECIMAL,
      allowNull: false
    },
    is_active: {
      type: DataTypes.BOOLEAN,
      allowNull: false,
      defaultValue: true
    },
    effective_from: {
      type: DataTypes.DATEONLY,
      allowNull: false
    },
    effective_to: {
      type: DataTypes.DATEONLY,
      allowNull: true
    }
  },
  {
    tableName: 'tax_rates',
    timestamps: false
  }
);

module.exports = TaxRate;
