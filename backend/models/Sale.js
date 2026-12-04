
const { DataTypes } = require('sequelize');
const sequelize = require('../config/sequelize');

const Sale = sequelize.define(
  'Sale',
  {
    id: {
      type: DataTypes.BIGINT,
      primaryKey: true,
      autoIncrement: true
    },
    client_sale_id: {
      type: DataTypes.UUID,
      allowNull: false
    },
    device_uuid: {
      type: DataTypes.UUID,
      allowNull: true
    },
    user_id: {
      type: DataTypes.BIGINT,
      allowNull: false
    },
    customer_id: {
      type: DataTypes.BIGINT,
      allowNull: true
    },
    cash_session_id: {
      type: DataTypes.BIGINT,
      allowNull: true
    },
    subtotal: {
      type: DataTypes.DECIMAL,
      allowNull: false,
      defaultValue: 0
    },
    discount: {
      type: DataTypes.DECIMAL,
      allowNull: false,
      defaultValue: 0
    },
    tax_amount: {
      type: DataTypes.DECIMAL,
      allowNull: false,
      defaultValue: 0
    },
    total_amount: {
      type: DataTypes.DECIMAL,
      allowNull: false,
      defaultValue: 0
    },
    sale_status: {
      type: DataTypes.STRING,
      allowNull: false,
      defaultValue: 'completed'
    },
    created_at: {
      type: DataTypes.DATE,
      allowNull: false
    }
  },
  {
    tableName: 'sales',
    timestamps: false
  }
);

module.exports = Sale;
