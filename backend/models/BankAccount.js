
const { DataTypes } = require('sequelize');
const sequelize = require('../config/sequelize');

const BankAccount = sequelize.define(
  'BankAccount',
  {
    id: {
      type: DataTypes.BIGINT,
      primaryKey: true,
      autoIncrement: true
    },
    bank_name: {
      type: DataTypes.STRING,
      allowNull: false
    },
    account_name: {
      type: DataTypes.STRING,
      allowNull: false
    },
    account_number: {
      type: DataTypes.STRING,
      allowNull: true
    },
    account_id: {
      type: DataTypes.BIGINT,
      allowNull: false
    },
    opening_balance: {
      type: DataTypes.DECIMAL,
      allowNull: false,
      defaultValue: 0
    },
    is_active: {
      type: DataTypes.BOOLEAN,
      allowNull: false,
      defaultValue: true
    }
  },
  {
    tableName: 'bank_accounts',
    timestamps: false
  }
);

module.exports = BankAccount;
