
const { DataTypes } = require('sequelize');
const sequelize = require('../config/sequelize');

const ExpenseCategory = sequelize.define(
  'ExpenseCategory',
  {
    id: {
      type: DataTypes.BIGINT,
      primaryKey: true,
      autoIncrement: true
    },
    category_name: {
      type: DataTypes.STRING,
      allowNull: false
    },
    account_id: {
      type: DataTypes.BIGINT,
      allowNull: false
    }
  },
  {
    tableName: 'expense_categories',
    timestamps: false
  }
);

module.exports = ExpenseCategory;
