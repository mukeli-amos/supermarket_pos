
const { DataTypes } = require('sequelize');
const sequelize = require('../config/sequelize');

const Account = sequelize.define(
  'Account',
  {
    id: {
      type: DataTypes.BIGINT,
      primaryKey: true,
      autoIncrement: true
    },
    account_code: {
      type: DataTypes.STRING,
      allowNull: false
    },
    account_name: {
      type: DataTypes.STRING,
      allowNull: false
    },
    account_type: {
      type: DataTypes.STRING,
      allowNull: false
    },
    parent_account_id: {
      type: DataTypes.BIGINT,
      allowNull: true
    },
    allow_posting: {
      type: DataTypes.BOOLEAN,
      allowNull: false,
      defaultValue: true
    },
    is_active: {
      type: DataTypes.BOOLEAN,
      allowNull: false,
      defaultValue: true
    },
    created_at: {
      type: DataTypes.DATE,
      allowNull: false
    }
  },
  {
    tableName: 'accounts',
    timestamps: false
  }
);

module.exports = Account;
