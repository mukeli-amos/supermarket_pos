
const { DataTypes } = require('sequelize');
const sequelize = require('../config/sequelize');

const Unit = sequelize.define(
  'Unit',
  {
    id: {
      type: DataTypes.BIGINT,
      primaryKey: true,
      autoIncrement: true
    },
    unit_name: {
      type: DataTypes.STRING,
      allowNull: false
    },
    abbreviation: {
      type: DataTypes.STRING,
      allowNull: false
    },
    unit_type: {
      type: DataTypes.STRING,
      allowNull: false
    }
  },
  {
    tableName: 'units',
    timestamps: false
  }
);

module.exports = Unit;
