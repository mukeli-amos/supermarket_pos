
const { DataTypes } = require('sequelize');
const sequelize = require('../config/sequelize');

const JournalEntry = sequelize.define(
  'JournalEntry',
  {
    id: {
      type: DataTypes.BIGINT,
      primaryKey: true,
      autoIncrement: true
    },
    entry_number: {
      type: DataTypes.STRING,
      allowNull: false
    },
    fiscal_period_id: {
      type: DataTypes.BIGINT,
      allowNull: true
    },
    entry_date: {
      type: DataTypes.DATEONLY,
      allowNull: false
    },
    description: {
      type: DataTypes.TEXT,
      allowNull: false
    },
    source_type: {
      type: DataTypes.STRING,
      allowNull: true
    },
    source_id: {
      type: DataTypes.BIGINT,
      allowNull: true
    },
    status: {
      type: DataTypes.STRING,
      allowNull: false,
      defaultValue: 'draft'
    },
    created_by: {
      type: DataTypes.BIGINT,
      allowNull: true
    },
    posted_at: {
      type: DataTypes.DATE,
      allowNull: true
    },
    created_at: {
      type: DataTypes.DATE,
      allowNull: false
    }
  },
  {
    tableName: 'journal_entries',
    timestamps: false
  }
);

module.exports = JournalEntry;
