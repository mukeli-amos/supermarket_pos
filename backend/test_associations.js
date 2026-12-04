
const { sequelize, ...models } = require('./models');

async function testAssociations() {
  try {
    await sequelize.authenticate();

    console.log('DATABASE CONNECTION SUCCESSFUL');

    console.log('\nMODEL ASSOCIATION COUNTS:');

    let totalAssociations = 0;

    for (const [modelName, model] of Object.entries(models)) {
      const count = Object.keys(model.associations).length;

      totalAssociations += count;

      if (count > 0) {
        console.log(`${modelName}: ${count} associations`);
      }
    }

    console.log('\nTOTAL REGISTERED MODELS:', Object.keys(models).length);
    console.log('TOTAL ASSOCIATIONS:', totalAssociations);

    console.log('\nASSOCIATION TEST SUCCESSFUL');

  } catch (error) {
    console.error('ASSOCIATION TEST FAILED:', error);

  } finally {
    await sequelize.close();
  }
}

testAssociations();
