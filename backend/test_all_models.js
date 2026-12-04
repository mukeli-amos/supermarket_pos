
const { sequelize, ...models } = require('./models');

async function testAllModels() {
  try {
    await sequelize.authenticate();

    console.log('DATABASE CONNECTION SUCCESSFUL');

    console.log('\nREGISTERED MODELS:');

    Object.keys(models).forEach((modelName, index) => {
      console.log(`${index + 1}. ${modelName}`);
    });

    console.log(`\nTOTAL MODELS: ${Object.keys(models).length}`);

  } catch (error) {
    console.error('MODEL REGISTRATION ERROR:', error.message);

  } finally {
    await sequelize.close();
  }
}

testAllModels();
