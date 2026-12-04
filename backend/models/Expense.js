
const { DataTypes } = require('sequelize');
const sequelize = require('../config/sequelize');

const Expense = sequelize.define(
  'Expense',
  {
    id: {
      type: DataTypes.BIGINT,
      primaryKey: true,
      autoIncrement: true
    },
    expense_category_id: {
      type: DataTypes.BIGINT,
      allowNull: false
    },
    user_id: {
      type: DataTypes.BIGINT,
      allowNull: false
    },
    description: {
      type: DataTypes.TEXT,
      allowNull: false
    },
    amount: {
      type: DataTypes.DECIMAL,
      allowNull: false
    },
    payment_method: {
      type: DataTypes.STRING,
      allowNull: false
    },
    bank_account_id: {
      type: DataTypes.BIGINT,
      allowNull: true
    },
    reference_number: {
      type: DataTypes.STRING,
      allowNull: true
    },
    expense_date: {
      type: DataTypes.DATEONLY,
      allowNull: false
    },
    expense_status: {
      type: DataTypes.STRING,
      allowNull: false,
      defaultValue: 'pending'
    },
    created_at: {
      type: DataTypes.DATE,
      allowNull: false
    }
  },
  {
    tableName: 'expenses',
    timestamps: false
  }
);

module.exports = Expense;
