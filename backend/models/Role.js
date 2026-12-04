
const { DataTypes } = require('sequelize');
const sequelize = require('../config/sequelize');

const Role = sequelize.define(
  'Role',
  {
    id: {
      type: DataTypes.BIGINT,
      primaryKey: true,
      autoIncrement: true
    },
    role_name: {
      type: DataTypes.STRING,
      allowNull: false
    }
  },
  {
    tableName: 'roles',
    timestamps: false
  }
);

module.exports = Role;
