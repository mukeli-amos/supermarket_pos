
const { DataTypes } = require('sequelize');
const sequelize = require('../config/sequelize');

const JournalEntryLine = sequelize.define(
  'JournalEntryLine',
  {
    id: {
      type: DataTypes.BIGINT,
      primaryKey: true,
      autoIncrement: true
    },
    journal_entry_id: {
      type: DataTypes.BIGINT,
      allowNull: false
    },
    account_id: {
      type: DataTypes.BIGINT,
      allowNull: false
    },
    description: {
      type: DataTypes.TEXT,
      allowNull: true
    },
    debit: {
      type: DataTypes.DECIMAL,
      allowNull: false,
      defaultValue: 0
    },
    credit: {
      type: DataTypes.DECIMAL,
      allowNull: false,
      defaultValue: 0
    }
  },
  {
    tableName: 'journal_entry_lines',
    timestamps: false
  }
);

module.exports = JournalEntryLine;
