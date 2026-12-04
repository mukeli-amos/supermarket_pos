
const { DataTypes } = require('sequelize');
const sequelize = require('../config/sequelize');

const CashSession = sequelize.define(
  'CashSession',
  {
    id: {
      type: DataTypes.BIGINT,
      primaryKey: true,
      autoIncrement: true
    },
    user_id: {
      type: DataTypes.BIGINT,
      allowNull: false
    },
    opening_cash: {
      type: DataTypes.DECIMAL,
      allowNull: false,
      defaultValue: 0
    },
    closing_cash: {
      type: DataTypes.DECIMAL,
      allowNull: true
    },
    opened_at: {
      type: DataTypes.DATE,
      allowNull: false
    },
    closed_at: {
      type: DataTypes.DATE,
      allowNull: true
    },
    session_status: {
      type: DataTypes.STRING,
      allowNull: false,
      defaultValue: 'open'
    }
  },
  {
    tableName: 'cash_sessions',
    timestamps: false
  }
);

module.exports = CashSession;
