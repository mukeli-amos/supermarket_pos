
const { DataTypes } = require('sequelize');
const sequelize = require('../config/sequelize');

const Return = sequelize.define(
  'Return',
  {
    id: {
      type: DataTypes.BIGINT,
      primaryKey: true,
      autoIncrement: true
    },
    sale_id: {
      type: DataTypes.BIGINT,
      allowNull: false
    },
    user_id: {
      type: DataTypes.BIGINT,
      allowNull: false
    },
    return_date: {
      type: DataTypes.DATE,
      allowNull: false
    },
    reason: {
      type: DataTypes.TEXT,
      allowNull: true
    },
    total_amount: {
      type: DataTypes.DECIMAL,
      allowNull: false,
      defaultValue: 0
    },
    return_status: {
      type: DataTypes.STRING,
      allowNull: false,
      defaultValue: 'completed'
    }
  },
  {
    tableName: 'returns',
    timestamps: false
  }
);

module.exports = Return;
