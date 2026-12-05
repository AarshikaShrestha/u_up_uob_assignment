const { run, initSchema } = require('./db');

const reset = async () => {
  try {
    await initSchema();
    await run('DELETE FROM alarm_history');
    await run('DELETE FROM user_badges');
    await run('DELETE FROM alarms');
    await run('DELETE FROM user_settings');
    await run('DELETE FROM users');
    console.log('Database successfully reset: 0 users, 0 alarms, 0 history, 0 badges.');
  } catch (err) {
    console.error('Reset error:', err);
  }
};

if (require.main === module) {
  reset().then(() => process.exit(0));
}

module.exports = reset;
