
const { DataTypes } = require('sequelize');
const sequelize = require('../config/sequelize');

const SystemSetting = sequelize.define(
  'SystemSetting',
  {
    id: {
      type: DataTypes.BIGINT,
      primaryKey: true,
      autoIncrement: true
    },
    setting_key: {
      type: DataTypes.STRING,
      allowNull: false
    },
    setting_value: {
      type: DataTypes.TEXT,
      allowNull: true
    },
    description: {
      type: DataTypes.TEXT,
      allowNull: true
    },
    updated_at: {
      type: DataTypes.DATE,
      allowNull: false,
      defaultValue: DataTypes.NOW
    }
  },
  {
    tableName: 'system_settings',
    timestamps: false
  }
);

module.exports = SystemSetting;
