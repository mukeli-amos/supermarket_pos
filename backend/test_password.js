
require('dotenv').config();

const bcrypt = require('bcryptjs');
const pool = require('./config/database');

async function testPassword() {
  try {
    const result = await pool.query(
      'SELECT username, password_hash FROM users WHERE username = $1',
      ['admin']
    );

    if (result.rows.length === 0) {
      console.log('Administrator not found.');
      return;
    }

    const hash = result.rows[0].password_hash;

    const password = 'amoree2026';

    const matches = await bcrypt.compare(password, hash);

    console.log('Password matches:', matches);
  } catch (error) {
    console.error(error.message);
  } finally {
    await pool.end();
  }
}

testPassword();
