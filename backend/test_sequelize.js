
require('dotenv').config();

const sequelize = require('./config/sequelize');

async function testConnection() {
  try {
    await sequelize.authenticate();

    console.log('SUCCESS: Sequelize connected to PostgreSQL.');

    const [results] = await sequelize.query(
      'SELECT NOW() AS server_time'
    );

    console.log('Database time:', results[0].server_time);

  } catch (error) {
    console.error('SEQUELIZE CONNECTION FAILED:', error.message);
    process.exitCode = 1;

  } finally {
    await sequelize.close();
  }
}

testConnection();
