
const { DataTypes } = require('sequelize');
const sequelize = require('../config/sequelize');

const FiscalPeriod = sequelize.define(
  'FiscalPeriod',
  {
    id: {
      type: DataTypes.BIGINT,
      primaryKey: true,
      autoIncrement: true
    },
    period_name: {
      type: DataTypes.STRING,
      allowNull: false
    },
    start_date: {
      type: DataTypes.DATEONLY,
      allowNull: false
    },
    end_date: {
      type: DataTypes.DATEONLY,
      allowNull: false
    },
    status: {
      type: DataTypes.STRING,
      allowNull: false,
      defaultValue: 'open'
    }
  },
  {
    tableName: 'fiscal_periods',
    timestamps: false
  }
);

module.exports = FiscalPeriod;
