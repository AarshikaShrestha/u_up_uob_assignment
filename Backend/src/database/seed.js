const { initSchema } = require('./db');

const seed = async () => {
  try {
    await initSchema();
    console.log('Database initialized cleanly without mock data. Ready for real user registration.');
  } catch (err) {
    console.error('Database initialization error:', err);
  }
};

if (require.main === module) {
  seed().then(() => process.exit(0));
}

module.exports = seed;
