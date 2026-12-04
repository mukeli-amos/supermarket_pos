
const {
  sequelize,
  Product,
  Category,
  Unit,
  ProductUnit
} = require('./models');

async function testProductAssociations() {
  try {
    await sequelize.authenticate();

    const products = await Product.findAll({
      include: [
        {
          model: Category,
          as: 'category',
          attributes: ['id', 'category_name'],
          required: false
        },
        {
          model: Unit,
          as: 'baseUnit',
          attributes: ['id', 'unit_name', 'abbreviation'],
          required: false
        },
        {
          model: ProductUnit,
          as: 'productUnits',
          required: false
        }
      ],
      order: [['id', 'ASC']],
      limit: 10
    });

    console.log('PRODUCT ASSOCIATIONS RETRIEVED SUCCESSFULLY:');
    console.log(JSON.stringify(products, null, 2));

  } catch (error) {
    console.error('PRODUCT ASSOCIATION ERROR:', error);

  } finally {
    await sequelize.close();
  }
}

testProductAssociations();
