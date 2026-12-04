
const { DataTypes } = require('sequelize');
const sequelize = require('../config/sequelize');

const SyncLog = sequelize.define(
  'SyncLog',
  {
    id: {
      type: DataTypes.BIGINT,
      primaryKey: true,
      autoIncrement: true
    },
    device_uuid: {
      type: DataTypes.UUID,
      allowNull: false
    },
    entity_type: {
      type: DataTypes.STRING,
      allowNull: false
    },
    client_record_id: {
      type: DataTypes.UUID,
      allowNull: false
    },
    sync_status: {
      type: DataTypes.STRING,
      allowNull: false,
      defaultValue: 'pending'
    },
    error_message: {
      type: DataTypes.TEXT,
      allowNull: true
    },
    synced_at: {
      type: DataTypes.DATE,
      allowNull: true
    },
    created_at: {
      type: DataTypes.DATE,
      allowNull: false,
      defaultValue: DataTypes.NOW
    }
  },
  {
    tableName: 'sync_logs',
    timestamps: false
  }
);

module.exports = SyncLog;
