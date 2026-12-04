
const { DataTypes } = require('sequelize');
const sequelize = require('../config/sequelize');

const SupplierPayment = sequelize.define(
  'SupplierPayment',
  {
    id: {
      type: DataTypes.BIGINT,
      primaryKey: true,
      autoIncrement: true
    },
    supplier_id: {
      type: DataTypes.BIGINT,
      allowNull: false
    },
    purchase_id: {
      type: DataTypes.BIGINT,
      allowNull: true
    },
    user_id: {
      type: DataTypes.BIGINT,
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
    reference_number: {
      type: DataTypes.STRING,
      allowNull: true
    },
    payment_status: {
      type: DataTypes.STRING,
      allowNull: false,
      defaultValue: 'pending'
    },
    payment_date: {
      type: DataTypes.DATE,
      allowNull: false
    }
  },
  {
    tableName: 'supplier_payments',
    timestamps: false
  }
);

module.exports = SupplierPayment;
