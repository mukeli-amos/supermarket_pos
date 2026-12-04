
const { DataTypes } = require('sequelize');
const sequelize = require('../config/sequelize');

const POSDevice = sequelize.define(
  'POSDevice',
  {
    device_uuid: {
      type: DataTypes.UUID,
      primaryKey: true,
      allowNull: false
    },
    device_name: {
      type: DataTypes.STRING,
      allowNull: false
    },
    device_type: {
      type: DataTypes.STRING,
      allowNull: false,
      defaultValue: 'computer'
    },
    is_active: {
      type: DataTypes.BOOLEAN,
      allowNull: false,
      defaultValue: true
    },
    last_sync_at: {
      type: DataTypes.DATE,
      allowNull: true
    },
    registered_at: {
      type: DataTypes.DATE,
      allowNull: false,
      defaultValue: DataTypes.NOW
    }
  },
  {
    tableName: 'pos_devices',
    timestamps: false
  }
);

module.exports = POSDevice;
