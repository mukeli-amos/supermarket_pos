
const sequelize = require('./config/sequelize');

async function testForeignKeys() {
  try {
    await sequelize.authenticate();

    const [results] = await sequelize.query(`
      SELECT
        tc.table_name,
        kcu.column_name,
        ccu.table_name AS referenced_table,
        ccu.column_name AS referenced_column,
        tc.constraint_name
      FROM information_schema.table_constraints AS tc
      JOIN information_schema.key_column_usage AS kcu
        ON tc.constraint_name = kcu.constraint_name
        AND tc.constraint_schema = kcu.constraint_schema
      JOIN information_schema.constraint_column_usage AS ccu
        ON ccu.constraint_name = tc.constraint_name
        AND ccu.constraint_schema = tc.constraint_schema
      WHERE tc.constraint_type = 'FOREIGN KEY'
        AND tc.constraint_schema = 'public'
      ORDER BY tc.table_name, kcu.column_name;
    `);

    console.log('DATABASE FOREIGN KEY RELATIONSHIPS:');
   console.log(JSON.stringify(results, null, 2));

    console.log('TOTAL FOREIGN KEYS:', results.length);

  } catch (error) {
    console.error('FOREIGN KEY TEST ERROR:', error.message);

  } finally {
    await sequelize.close();
  }
}

testForeignKeys();
