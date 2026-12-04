const sequelize = require('./config/sequelize');
const Product = require('./models/Product');

async function testProducts() {
  try {
    await sequelize.authenticate();

    const products = await Product.findAll({
      limit: 5,
      order: [['id', 'ASC']]
    });

    console.log('PRODUCTS RETRIEVED SUCCESSFULLY:');
    console.log(JSON.stringify(products, null, 2));

  } catch (error) {
    console.error('PRODUCT MODEL ERROR:', error.message);

  } finally {
    await sequelize.close();
  }
}

testProducts();