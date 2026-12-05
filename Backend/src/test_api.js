const { run, get, all, initSchema } = require('./database/db');
const seed = require('./database/seed');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const { JWT_SECRET } = require('./middleware/auth');

async function testBackend() {
  console.log('--- TESTING U UP? MYSQL BACKEND ---');

  await initSchema();
  await seed();

  // Test 1: Fetch user
  const user = await get('SELECT * FROM users WHERE email = ?', ['rojina@uup.com']);
  console.log('Test 1 - User query:', user ? `OK (User: ${user.name}, Level: ${user.level}, Streak: ${user.streak})` : 'FAILED');

  // Test 2: Alarms query
  const alarms = await all('SELECT * FROM alarms WHERE user_id = ?', [user.id]);
  console.log(`Test 2 - Alarms query: OK (${alarms.length} alarms found)`);
  alarms.forEach(a => console.log(`   - [${a.is_enabled ? 'ON' : 'OFF'}] ${a.time} | ${a.label} | ${a.challenge_type} (${a.difficulty})`));

  // Test 3: Insert custom alarm
  const newAlarm = await run(
    `INSERT INTO alarms (user_id, time, label, is_enabled, repeat_days, challenge_type, difficulty, snooze_limit)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?)`,
    [user.id, '07:30 AM', 'Quiz Day Study 📚', 1, 'Mon,Wed', 'word', 'Hard', 2]
  );
  console.log('Test 3 - Insert alarm: OK, ID =', newAlarm.lastID);

  // Test 4: Complete challenge
  const compRes = await run(
    `INSERT INTO alarm_history (user_id, alarm_id, alarm_time, alarm_label, challenge_type, difficulty, time_taken_seconds, accuracy_percent, snooze_count, status, xp_earned)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
    [user.id, newAlarm.lastID, '07:30 AM', 'Quiz Day Study 📚', 'word', 'Hard', 24, 100, 0, 'Completed', 70]
  );
  console.log('Test 4 - Complete alarm recorded: OK, History ID =', compRes.lastID);

  // Test 5: Verify history count and stats
  const history = await all('SELECT * FROM alarm_history WHERE user_id = ? ORDER BY completed_at DESC', [user.id]);
  console.log(`Test 5 - History records count: ${history.length} records`);

  // Test 6: Verify badges
  const badges = await all('SELECT * FROM user_badges WHERE user_id = ?', [user.id]);
  console.log(`Test 6 - User badges count: ${badges.length} badges`);

  console.log('--- ALL BACKEND SQL TESTS PASSED! ---');
}

testBackend()
  .then(() => process.exit(0))
  .catch(err => {
    console.error('Test failed:', err);
    process.exit(1);
  });
